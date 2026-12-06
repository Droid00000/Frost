# frozen_string_literal: true

module Boosters
  # Edit a booster role's gradient.
  def self.booster_role_gradient(event)
    unless event.user.premium_since
      event.edit_response(content: REPLY.MEMBER_MISSING_BOOST)
      return
    end

    unless event.guild_features.include?(:ENHANCED_ROLE_COLORS)
      event.edit_response(content: REPLY.GUILD_MISSING_ENHANCED_ROLE_COLORS)
      return
    end

    unless event.guild.bot.can_manage_roles?
      event.edit_response(content: REPLY.BOT_MISSING_PERMISSIONS)
      return
    end

    unless (settings = BOT.boosters_cache.fetch_guild(event.guild_id))
      event.edit_response(content: REPLY.GUILD_UNCONFIGURED)
      return
    end

    if settings.no_gradient?
      event.edit_response(content: REPLY.GRADIENT_ROLES_DISABLED)
      return
    end

    if settings.banned?(event.user.id)
      event.edit_response(content: REPLY.MEMBER_BANNED_BOOSTER_PERKS)
      return
    end

    booster = settings.fetch_booster(event.user.id)

    if !booster || !(role = event.guild.role(booster.role_id))
      event.edit_response(content: REPLY.BOOSTER_ROLE_NOT_FOUND)
      return
    end

    # EPHEMERAL and IS_COMPONENTS_V2 message flags.
    flags = (1 << 6) | (1 << 15)

    # Whether or not the role has a two-point gradient.
    gradient = !role.tertiary_color && role.secondary_color

    # Whether or not the role's gradient is the holographic preset.
    holographic = role.tertiary_color && role.secondary_color

    event.edit_response(flags: flags) do |_, ui|
      # The entire response is wrapped in a container.
      ui.container(spoiler: false) do |container|
        container.text_display(content: "### Role Styles")

        container.separator(divider: true, spacing: :small)

        container.section do |section|
          section.text_display(content: ELEMENTS.CUSTOM_GRADIENT_OVERVIEW)

          section.overflow_menu do |overflow|
            overflow.group do |menu|
              menu.item(
                style: :default,
                emoji: 1_580_065_494_923_219_004,
                label: "#{gradient ? 'Edit' : 'Apply'} Gradient",
                custom_id: "booster_role_gradient_set_custom_gradient"
              )

              menu.item(
                style: :danger,
                disabled: !gradient,
                label: "Remove Gradient",
                emoji: 1_580_063_956_393_918_504,
                custom_id: "booster_role_gradient_delete_custom_gradient"
              )
            end
          end
        end

        container.section do |section|
          section.text_display(content: ELEMENTS.HOLOGRAPHIC_GRADIENT_OVERVIEW)

          section.overflow_menu do |overflow|
            overflow.group do |menu|
              menu.item(
                style: :default,
                disabled: holographic,
                label: "Apply Gradient",
                emoji: 1_580_065_494_923_219_004,
                custom_id: "booster_role_gradient_set_holographic_gradient"
              )

              menu.item(
                style: :danger,
                disabled: !holographic,
                label: "Remove Gradient",
                emoji: 1_580_063_956_393_918_504,
                custom_id: "booster_role_gradient_delete_holographic_gradient"
              )
            end
          end
        end

        container.separator(divider: true, spacing: :small)

        container.text_display(content: ELEMENTS.HOLOGRAPHIC_CUSTOM_COLORS_UNSUPPORTED)
      end
    end
  end

  def self.booster_role_gradient_modal(event)
    unless event.user.premium_since
      event.send_message(
        content: REPLY.MEMBER_MISSING_BOOST, ephemeral: true
      )

      return
    end

    unless event.guild_features.include?(:ENHANCED_ROLE_COLORS)
      event.send_message(
        content: REPLY.GUILD_MISSING_ENHANCED_ROLE_COLORS, ephemeral: true
      )

      return
    end

    unless event.guild.bot.can_manage_roles?
      event.send_message(
        content: REPLY.BOT_MISSING_PERMISSIONS, ephemeral: true
      )

      return
    end

    unless (settings = BOT.boosters_cache.fetch_guild(event.guild_id))
      event.send_message(
        content: REPLY.GUILD_UNCONFIGURED, ephemeral: true
      )

      return
    end

    if settings.no_gradient?
      event.send_message(
        content: REPLY.GRADIENT_ROLES_DISABLED, ephemeral: true
      )

      return
    end

    if settings.banned?(event.user.id)
      event.send_message(
        content: REPLY.MEMBER_BANNED_BOOSTER_PERKS, ephemeral: true
      )

      return
    end

    booster = settings.fetch_booster(event.user.id)

    if !booster || !(role = event.guild.role(booster.role_id))
      event.send_message(
        content: REPLY.BOOSTER_ROLE_NOT_FOUND, ephemeral: true
      )

      return
    end

    payload = {
      primary_color: event.get_component("primary").value,
      secondary_color: event.get_component("secondary").value,
      tertiary_color: nil
    }

    begin
      role.modify(**payload, reason: "Booster Roles (ID: #{event.user.id})")
    rescue Discordrb::Errors::NoPermission, Discordrb::Errors::NotFound
      event.send_message(
        content: REPLY.BOOSTER_ROLE_EDIT_BOT_MAX_ROLE_BELOW, ephemeral: true
      )
    end

    event.send_message(content: REPLY.BOOSTER_ROLE_EDIT_SUCCESSFUL, ephemeral: true)
  end
end
