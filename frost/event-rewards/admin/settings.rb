# frozen_string_literal: true

module EventRoles
  # Configure an event role.
  def self.event_role_settings(event)
    unless event.user.can_manage_roles?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    event.show_modal(title: "Settings", custom_id: "event_role_settings") do |ui|
      ui.label(label: "Role", description: "The role that you want to configure.") do |label|
        label.role_select(
          max_values: 1,
          required: true,
          custom_id: "event_role",
          placeholder: "Role Picker"
        )
      end

      ui.label(label: "Add Members", description: "The members that you want to link to the role.") do |label|
        label.user_select(
          max_values: 25,
          required: false,
          custom_id: "add_members",
          placeholder: "Member Picker"
        )
      end

      ui.label(label: "Remove Members", description: "The members that you want to un-link from the role.") do |label|
        label.user_select(
          max_values: 25,
          required: false,
          custom_id: "remove_members",
          placeholder: "Member Picker"
        )
      end
    end
  end

  # Update the configuration for an event role.
  def self.settings_modal_submit(event)
    unless event.user.can_manage_roles?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    id = event.find_component("event_role").values[0]

    unless (guild_role = event.guild.role(id))
      event.edit_response(content: REPLY.GUILD_ROLE_NOT_FOUND)
      return
    end

    if guild_role >= event.user.highest_role && !event.user.owner?
      event.edit_response(content: REPLY.USER_MAX_ROLE_BELOW_CONFIGURE_TARGET)
      return
    end

    if guild_role.id == event.guild_id
      event.edit_response(content: REPLY.INVALID_CONFIGURE_TARGET_EVERYONE_ROLE)
      return
    end

    if guild_role.managed? || guild_role.bot_id ||
       guild_role.integration_id || guild_role.connections? ||
       guild_role.premium_subscriber? || guild_role.available_for_purchase?
      event.edit_response(content: REPLY.INVALID_CONFIGURE_TARGET_MANAGED_ROLE)
      return
    end

    event_role = BOT.event_roles_cache.create_role(id: id, guild: event.guild)

    event.edit_response(
      **BOT.no_mentions,
      content: format(REPLY.ROLE_CONFIGURE_SUCCESSFUL, id)
    )

    event_role&.modify_users(
      add: event.find_component("add_members")&.values,
      remove: event.find_component("remove_members")&.values
    )
  end
end
