# frozen_string_literal: true

module EventRoles
  # Delete an event role.
  def self.event_role_disable(event)
    unless event.user.can_manage_roles?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    id = event.options[:role].to_i

    unless (guild_role = event.guild.role(id))
      event.edit_response(content: REPLY.GUILD_ROLE_NOT_FOUND)
      return
    end

    if guild_role >= event.user.highest_role && !event.user.owner?
      event.edit_response(content: REPLY.USER_MAX_ROLE_BELOW_CONFIGURE_TARGET)
      return
    end

    event.edit_response(
      **BOT.no_mentions,
      content: format(REPLY.EVENT_ROLE_DELETE_CONFIGURE_SUCCESS, id)
    )

    BOT.event_roles_cache.delete_role(id)
  end
end
