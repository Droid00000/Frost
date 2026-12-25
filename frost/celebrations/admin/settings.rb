# frozen_string_literal: true

module Celebrations
  # Configure the celebrations feature.
  def self.birthday_admin_settings(event)
    unless event.user.can_administrate?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    settings = BOT.celebrations_cache.fetch_guild(event.guild_id)
    role_default = settings && event.guild.role(settings.role_id) ? [settings.role_id] : nil
    channel_default = settings && event.bot.channel(settings.channel_id) ? [settings.channel_id] : nil

    event.show_modal(title: "Settings", custom_id: "birthday_settings#{event.interaction.id}") do |modal|
      modal.label(label: "Role", description: "The role that members should be given on their birthday.") do |label|
        label.role_select(
          max_values: 1,
          required: true,
          custom_id: "role_picker",
          default_values: role_default
        )
      end

      modal.label(label: "Channel", description: "The channel where birthday annoucements should be sent.") do |label|
        label.channel_select(
          max_values: 1,
          required: false,
          custom_id: "channel_picker",
          default_values: channel_default,
          types: %i[
            text
            announcement
            public_thread
            announcement_thread
          ]
        )
      end
    end
  end

  # Update the configuration for a guild.
  def self.settings_modal_submit(event)
    unless event.user.can_administrate?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    roles = event.find_component("role_picker")
    channels = event.find_component("channel_picker")
    selected_role = event.guild.role(roles.values.first)

    if selected_role && selected_role > event.user.top_role && !event.user.owner?
      event.edit_response(content: REPLY.USER_MAX_ROLE_BELOW_CONFIGURE_TARGET)
      return
    end

    if selected_role.id == event.guild_id
      event.edit_response(content: REPLY.INVALID_CONFIGURE_TARGET_EVERYONE_ROLE)
      return
    end

    if guild_role.managed? || guild_role.bot_id ||
       guild_role.integration_id || guild_role.connections? ||
       guild_role.premium_subscriber? || guild_role.available_for_purchase?
      event.edit_response(content: REPLY.INVALID_CONFIGURE_TARGET_MANAGED_ROLE)
      return
    end

    action = BOT.celebrations_cache.create_guild(
      id: event.guild_id,
      role: selected_role,
      setup_by: event.user,
      channel: channels.values.first
    )

    if action == :GUILD_ROW_UPDATE
      event.edit_response(content: REPLY.CONFIGURE_SUCCESS_UPDATE)
    else
      event.edit_response(content: REPLY.CONFIGURE_SUCCESS_CREATE)
    end
  end
end
