source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

# Specify your gem's dependencies in barley.gemspec.
gemspec

# Test against a given minor version of Rails, e.g. RAILS_VERSION=7.2 bundle install
gem "rails", "~> #{ENV["RAILS_VERSION"]}.0" if ENV["RAILS_VERSION"]
# Rails before 8.1 does not run with Minitest 6
gem "minitest", "< 6" if ENV["RAILS_VERSION"] && Gem::Version.new(ENV["RAILS_VERSION"]) < Gem::Version.new("8.1")

gem "puma"

gem "sqlite3", "~> 2.1"

gem "debug", ">= 1.0.0", group: :development
gem "standard", group: :development

gem "minitest-mock", ">= 5.27"
