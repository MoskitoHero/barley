# Checks Barley for speed and allocation regressions, with no extra gem.
#
#   bundle exec ruby benchmarks/regression.rb         # the working copy
#   bundle exec ruby benchmarks/regression.rb main    # the working copy against the lib of a git revision
require "bundler/setup"
require "json"
require "tmpdir"

if (lib = ENV["BARLEY_LIB"])
  require "active_support"
  require "active_support/core_ext"
  $LOAD_PATH.unshift(lib)
  require "barley"
  RubyVM::YJIT.enable unless ENV["NO_YJIT"]

  Item = Struct.new(:id, :name)
  User = Struct.new(:id, :name, :email, :groups, :profile)

  class ItemSerializer < Barley::Serializer
    attributes :id, :name
  end

  class UserSerializer < Barley::Serializer
    attributes :id, :name, :email
    attribute(:upper_name) { object.name.upcase }
    many :groups, serializer: ItemSerializer
    one(:profile) { attributes :id, :name }
  end

  user = User.new(1, "John", "john@example.com", Array.new(20) { |i| Item.new(i, "group#{i}") }, Item.new(1, "profile"))
  scenarios = {
    "plain" => -> { UserSerializer.new(user).serializable_hash },
    "cached" => -> { UserSerializer.new(user, cache: true).serializable_hash },
    "context" => -> { UserSerializer.new(user).with_context(user: 1, locale: :en).serializable_hash }
  }

  results = scenarios.to_h do |name, scenario|
    5_000.times { scenario.call } # warm up
    GC.start
    before = GC.stat(:total_allocated_objects)
    scenario.call
    allocations = GC.stat(:total_allocated_objects) - before
    # The median of 7 runs is steady enough to compare two runs
    timings = Array.new(7) do
      start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      20_000.times { scenario.call }
      (Process.clock_gettime(Process::CLOCK_MONOTONIC) - start) / 20_000 * 1e6
    end
    [name, {"us" => timings.sort[3], "allocations" => allocations}]
  end
  puts results.to_json
  exit
end

root = File.expand_path("..", __dir__)
run = ->(lib) { JSON.parse(IO.popen({"BARLEY_LIB" => lib}, ["ruby", __FILE__], &:read)) }

Dir.mktmpdir do |dir|
  base = nil
  if (revision = ARGV.first)
    system("git -C #{root} archive #{revision} lib | tar -x -C #{dir}", exception: true)
    base = run.call("#{dir}/lib")
  end
  current = run.call("#{root}/lib")

  puts "                  us/call      allocations"
  current.each do |name, now|
    if base
      was = base.fetch(name)
      puts format("%-8s %7.2f -> %5.2f %8d -> %4d  (%+.1f%% time)", name, was["us"], now["us"], was["allocations"], now["allocations"], (now["us"] / was["us"] - 1) * 100)
    else
      puts format("%-8s %16.2f %16d", name, now["us"], now["allocations"])
    end
  end
end
