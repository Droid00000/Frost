# frozen_string_literal: true

module ModerationCommands
  extend Discordrb::EventContainer

  application_command(:robomod).subcommand(:settings) do |event|
    Moderation.robomod_settings(event)
  end

  application_command(:robomod).subcommand(:disable) do |event|
    event.defer(ephemeral: true)
    Moderation.robomod_disable(event)
  end

  modal_submit(custom_id: /robomod_settings\d+/) do |event|
    event.defer(ephemeral: true)
    Moderation.settings_modal_submit(event)
  end

  message_update do |event|
    # Moderation.check_message_spam(event)
  end

  message_create do |event|
    # Moderation.check_message_spam(event)
  end
end
