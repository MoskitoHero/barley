class Group < ApplicationRecord
  include Barley::Serializable

  serializer GroupSerializer

  has_many :memberships
  has_many :users, through: :memberships

  scope :active, -> { where(active: true) }
end
