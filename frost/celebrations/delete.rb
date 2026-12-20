# frozen_string_literal: true

module Celebrations
  # Delete a user's birthdate.
  def self.birthday_delete(event)
    if BOT.celebrations_cache.delete_user(id: event.user)
      event.edit_response(content: REPLY.BIRTHDATE_DELETE_SUCCESS)
    else
      event.edit_response(content: REPLY.USER_BIRTHDATE_UNCONFIGURED)
    end
  end
end
