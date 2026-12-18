# frozen_string_literal: true

module Moderation
  # RoboMod settings for a guild.
  class Guild
    # @return [Integer] the ID of the guild on Discord.
    attr_reader :id

    # @return [Integer] the ID of the alert channel in the guild.
    attr_reader :channel_id

    # @return [Set<Integer>] the IDs of the exempt roles in the guild.
    attr_reader :exempt_roles

    # @return [Set<Integer>] the IDs of the exempt channels in the guild.
    attr_reader :exempt_channels

    # @!visibility private
    def initialize(new_state)
      @users = {}
      @users_lock = Mutex.new

      update_state(new_state)
    end

    #  ####  ###   ## ######## ######## ########  ##    ##    ###    ##        ######
    #   ##   ###   ##    ##    ##       ##     ## ###   ##   ## ##   ##       ##    ##
    #   ##   ####  ##    ##    ##       ##     ## ####  ##  ##   ##  ##       ##
    #   ##   ## ## ##    ##    ######   ########  ## ## ## ##     ## ##        ######
    #   ##   ##  ####    ##    ##       ##   ##   ##  #### ######### ##             ##
    #   ##   ##   ###    ##    ##       ##    ##  ##   ### ##     ## ##       ##    ##
    #  ####  ##    ##    ##    ######## ##     ## ##    ## ##     ## ########  ######

    # @!visibility private
    def update_state(new_state)
      @id = new_state[:guild_id]
      @channel_id = new_state[:channel_id]
      @exempt_roles = Set.new(new_state[:exempt_roles] || [])
      @exempt_channels = Set.new(new_state[:exempt_channels] || [])
    end
  end
end
