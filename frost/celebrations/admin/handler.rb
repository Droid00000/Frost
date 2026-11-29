# frozen_string_literal: true

module CelebrationCommands
  extend Discordrb::EventContainer

  modal_submit(custom_id: "birthday_settings") do |event|
    event.defer(ephemeral: true)
    Celebrations.settings_modal_submit(event)
  end

  application_command(:birthday).group(:admin) do |group|
    group.subcommand(:settings) do |event|
      event.defer(ephemeral: true)
      Celebrations.birthday_admin_settings(event)
    end

    group.subcommand(:disable) do |event|
      event.defer(ephemeral: true)
      Celebrations.birthday_admin_disable(event)
    end
  end
end
