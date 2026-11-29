# frozen_string_literal: true

module Boosters
  # Disable the booster perks feature.
  def self.booster_admin_disable(event)
    unless event.user.can_manage_roles?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    if BOT.boosters_cache.delete_guild(event.guild_id)
      event.edit_response(content: REPLY.DELETE_CONFIGURE_SUCCESS)
    else
      event.edit_response(content: REPLY.GUILD_UNCONFIGURED)
    end
  end
end
