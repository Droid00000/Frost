# frozen_string_literal: true

module PersonalThings
  # Event handler for the bot's owner menu.
  def self.owner_page(event)
    if event.user.id != BOT.config.owner_id
      event.respond(content: REPLY.INVALID_TIMEZONE, ephemeral: true)
      return
    end

    # EPHEMERAL and IS_COMPONENTS_V2 message flags.
    flags = (1 << 6) | (1 << 15)

    event.respond(flags: flags) do |_, ui|
      # The entire response is wrapped in a container.
      ui.container do |container|
        container.text_display(content: "### Control Panel\n-# Welcome back Big Droid.")

        container.separator(spacing: :small, divider: true)

        container.section do |section|
          section.text_display(content: "**Restart**\n-# Restart the bot.")
          section.button(style: :primary, label: "Reboot", custom_id: "owner_page_restart")
        end

        container.separator(spacing: :small, divider: false)

        container.section do |section|
          section.text_display(content: "**Logging**\n-# View the bot's logfile.")
          section.button(style: :primary, label: "Viewer", custom_id: "owner_page_logging")
        end

        container.separator(spacing: :small, divider: false)

        container.section do |section|
          section.text_display(content: "**Evaluate**\n-# Run some Ruby code.")
          section.button(style: :primary, label: "Runner", custom_id: "owner_page_evaluate")
        end

        container.separator(spacing: :small, divider: true)

        # Number of Gateway events that the bot has recieved.
        count = Frost::Utilities.delimit(BOT.event_counter)

        # Number of guilds that the bot is currently a member of.
        guilds = Frost::Utilities.delimit(BOT.discord.guilds.size)

        container.section do |section|
          section.text_display(content: "**Gateway**\n-# Guild Count: #{guilds}\n-# Events Seen: #{count}\n-# Login Time: <t:#{BOT.ready_at}:d>\n")
          section.button(style: :danger, label: "Logout", custom_id: "owner_page_shutdown")
        end
      end
    end
  end

  # Event handler for the owner_page_restart button.
  def self.owner_page_restart(event)
    if event.user.id != BOT.config.owner_id
      event.send_message(
        content: REPLY.USER_NOT_BOT_OWNER, ephemeral: true
      )
      return
    end

    event.send_message(
      content: REPLY.PROCESS_RESTARTING_NOW, ephemeral: true
    )

    Kernel.exec("bundle exec ruby core.rb")
  end

  # Event handler for the owner_page_shutdown button.
  def self.owner_page_shutdown(event)
    if event.user.id != BOT.config.owner_id
      event.send_message(
        content: REPLY.USER_NOT_BOT_OWNER, ephemeral: true
      )
      return
    end

    event.send_message(
      content: REPLY.PROCESS_TERMINATING_NOW, ephemeral: true
    )

    Kernel.exit(0)
  end

  # Event handler for the owner_page_logging button.
  def self.owner_page_logging(event)
    if event.user.id != BOT.config.owner_id
      event.send_message(
        content: REPLY.USER_NOT_BOT_OWNER, ephemeral: true
      )
      return
    end

    name = "logs.txt"

    disk = File.readlines(name, chomp: true) if File.exist?(name)

    logs = (disk || []).concat(Frost::SimpleLogger::LOG_MESSAGES)

    file = StringIO.new(logs.empty? ? "" : logs.join("\n"), "rb")

    event.send_message(
      attachments: [{ filename: name, file: file }], ephemeral: true
    )
  end

  # Event handler for the owner_page_evaluate button.
  def self.owner_page_evaluate(event)
    if event.user.id != BOT.config.owner_id
      event.send_message(
        content: REPLY.USER_NOT_BOT_OWNER, ephemeral: true
      )
      return
    end

    id = "owner_page_evaluate"

    event.show_modal(title: "Evaluate", custom_id: id) do |ui|
      ui.label(label: "Code") do |label|
        label.text_input(style: :paragraph, custom_id: "code")
      end
    end
  end

  # Event handler for the owner_page_evaluate modal.
  def self.evaluate_modal_submit(event)
    if event.user.id != BOT.config.owner_id
      event.edit_response(content: REPLY.USER_NOT_BOT_OWNER)
      return
    end

    # Transform mobile smart quotes to normal quotes.
    (code = event.value("code")).gsub!(/[‘’“”]/, '"')

    begin
      code = eval(code) # rubocop:disable Security/Eval
    rescue StandardError, SyntaxError => e
      code = "#{e.backtrace.join("\n")}\n#{e.message}"
    end

    code = if (string = code.inspect).length > 100
             value = PP.pp(code, +"")
             bytes = StringIO.new(value, "rb")
             { file: bytes, filename: "output.rb" }
           else
             string
           end

    if code.is_a?(Hash)
      event.edit_response(attachments: [code])
    elsif code.to_s.empty?
      event.edit_response(content: REPLY.EVAL_NO_CONTENT)
    else
      event.edit_response(content: "```ruby\n#{code}\n```")
    end
  end
end
