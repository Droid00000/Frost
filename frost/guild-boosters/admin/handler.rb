# frozen_string_literal: true

module BoosterCommands
  extend Discordrb::EventContainer

  modal_submit(custom_id: /booster_settings\d+/) do |event|
    event.defer(ephemeral: true)
    Boosters.settings_modal_submit(event)
  end

  application_command(:booster).group(:admin) do |group|
    group.subcommand(:settings) do |event|
      Boosters.booster_admin_settings(event)
    end

    group.subcommand(:disable) do |event|
      event.defer(ephemeral: true)
      Boosters.booster_admin_disable(event)
    end

    group.subcommand(:remove) do |event|
      event.defer(ephemeral: true)
      Boosters.booster_admin_remove(event)
    end

    group.subcommand(:unban) do |event|
      event.defer(ephemeral: true)
      Boosters.booster_admin_unban(event)
    end

    group.subcommand(:ban) do |event|
      event.defer(ephemeral: true)
      Boosters.booster_admin_ban(event)
    end

    group.subcommand(:add) do |event|
      event.defer(ephemeral: true)
      Boosters.booster_admin_add(event)
    end
  end
end
