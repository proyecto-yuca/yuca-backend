require 'net/http'
require 'uri'
require 'json'

class IotCommandService
  NODE_RED_URL = ENV.fetch('IOT_NODE_RED_URL', 'https://10.8.0.2/node-red/comando')

  def self.send_command(iot_token, action)
    new(iot_token, action).execute
  end

  def initialize(iot_token, action)
    @iot_token = iot_token
    @action = action
  end

  def execute
    Rails.logger.info "[IotCommandService] Sending command: #{@action} to #{NODE_RED_URL}"

    uri = URI(NODE_RED_URL)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == 'https'
    http.verify_mode = OpenSSL::SSL::VERIFY_NONE
    http.open_timeout = 5
    http.read_timeout = 10

    request = Net::HTTP::Post.new(uri.path)
    request['X-Control-Token'] = @iot_token
    request['Content-Type'] = 'application/json'
    request.body = { accion: @action }.to_json

    Rails.logger.info "[IotCommandService] Request body: #{request.body}"

    response = http.request(request)

    Rails.logger.info "[IotCommandService] Response code: #{response.code}, body: #{response.body}"

    parse_response(response)
  rescue Net::OpenTimeout, Net::ReadTimeout => e
    Rails.logger.error "[IotCommandService] Timeout: #{e.class} - #{e.message}"
    { ok: false, error: "Timeout conectando a Node-Red en #{NODE_RED_URL}" }
  rescue Errno::ECONNREFUSED => e
    Rails.logger.error "[IotCommandService] Connection refused: #{e.message}"
    { ok: false, error: "No se puede conectar a Node-Red en #{NODE_RED_URL} (conexión rechazada)" }
  rescue StandardError => e
    Rails.logger.error "[IotCommandService] Error: #{e.class} - #{e.message}\n#{e.backtrace.join("\n")}"
    { ok: false, error: "#{e.class}: #{e.message}" }
  end

  private

  def parse_response(response)
    code = response.code.to_i

    if code == 200
      result = JSON.parse(response.body).symbolize_keys
      Rails.logger.info "[IotCommandService] Success: #{result}"
      return result
    end

    if code.in?([400, 401, 502])
      result = JSON.parse(response.body).symbolize_keys
      Rails.logger.warn "[IotCommandService] HTTP #{code}: #{result}"
      return result
    end

    Rails.logger.error "[IotCommandService] Unexpected status code: #{code}"
    { ok: false, error: "HTTP #{code}" }
  rescue JSON::ParserError => e
    Rails.logger.error "[IotCommandService] JSON parse error: #{e.message}, body: #{response.body}"
    { ok: false, error: "Invalid JSON response" }
  end
end
