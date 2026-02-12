module Api
  module TokenAuthentication
    extend ActiveSupport::Concern

    included do
      before_action :authenticate_api_token
      attr_reader :current_user
    end

    private

    def authenticate_api_token
      token = extract_token_from_header
      @current_user = ApiToken.authenticate(token)

      unless @current_user
        render json: { error: "Unauthorized" }, status: :unauthorized
        return
      end

      update_agent_info_from_headers
    end

    def extract_token_from_header
      auth_header = request.headers["Authorization"]
      return nil unless auth_header

      # Expected format: "Bearer <token>"
      match = auth_header.match(/\ABearer\s+(.+)\z/i)
      match&.[](1)
    end

    def update_agent_info_from_headers
      agent_name = safe_header("X-Agent-Name")
      agent_emoji = safe_header("X-Agent-Emoji")

      updates = { agent_last_active_at: Time.current }
      updates[:agent_name] = agent_name if agent_name.present?
      updates[:agent_emoji] = agent_emoji if agent_emoji.present?

      current_user.update_columns(updates)
    end

    def safe_header(name)
      value = request.headers[name]
      return nil if value.nil?

      str = value.to_s.dup
      str.force_encoding("UTF-8") if str.encoding == Encoding::ASCII_8BIT
      str = str.encode("UTF-8", invalid: :replace, undef: :replace, replace: "") unless str.valid_encoding?
      str
    end
  end
end
