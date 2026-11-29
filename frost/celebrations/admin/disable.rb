# frozen_string_literal: true

module Celebrations
  # Disable the celebrations feature.
  def self.birthday_admin_disable(event)
    unless event.user.can_administrate?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    result = BOT.celebrations_cache.delete_guild(event.guild_id)

    if result.nil?
      event.edit_response(content: DELETE_CONFIGURE_SUCCESS)
    else
      event.edit_response(content: GUILD_UNCONFIGURED)
    end
  end
end
