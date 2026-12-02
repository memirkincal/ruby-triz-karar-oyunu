# frozen_string_literal: true

require 'json'
require 'net/http'
require 'uri'

class DecisionClient
  ENDPOINT = URI('https://openrouter.ai/api/alpha/decisions').freeze
  MODEL = 'typesafe/jev-1.14'
  Result = Data.define(:choice, :probabilities, :milliseconds, :error)

  def initialize(api_key:, transport: nil)
    raise ArgumentError, 'OpenRouter anahtarını OPENROUTER_API_KEY ortam değişkenine ekleyin.' if api_key.strip.empty?

    @api_key = api_key
    @transport = transport || method(:post)
  end

  def decide(state:, instructions:, options:)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    payload = { model: MODEL, state: state, questions: {
      decision: { type: 'choice', instructions: instructions, criteria: options }
    } }
    response = @transport.call(JSON.generate(payload))
    unless response.code == '200'
      return failure(started, "OpenRouter isteği başarısız (HTTP #{response.code}).")
    end

    answer = JSON.parse(response.body).dig('answers', 'decision')
    unless valid?(answer, options)
      return failure(started, 'OpenRouter yanıtı geçerli bir karar dağılımı içermiyor.')
    end

    Result.new(choice: answer.fetch('choice'), probabilities: answer.fetch('probabilities').freeze,
               milliseconds: elapsed(started), error: nil)
  rescue JSON::ParserError, TypeError, NoMethodError
    failure(started, 'OpenRouter yanıtı okunamadı.')
  rescue Net::OpenTimeout, Net::ReadTimeout, Net::WriteTimeout
    failure(started, 'OpenRouter bağlantısı zaman aşımına uğradı.')
  rescue SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError, Net::HTTPBadResponse
    failure(started, 'OpenRouter bağlantısı kurulamadı veya kesildi.')
  end

  private

  def valid?(answer, options)
    return false unless answer.is_a?(Hash) && answer['type'] == 'choice' && options.key?(answer['choice'])

    probabilities = answer['probabilities']
    return false unless probabilities.is_a?(Hash) && probabilities.keys.sort == options.keys.sort
    return false unless probabilities.values.all? { |value| value.is_a?(Numeric) && value.between?(0, 1) }

    # Dağılım iki ondalığa yuvarlanmışsa her seçenek en fazla 0,005 sapabilir.
    tolerance = 0.005 * options.size + 0.000001
    (probabilities.values.sum - 1).abs <= tolerance &&
      probabilities.values.max - probabilities.fetch(answer.fetch('choice')) <= 0.010001
  end

  def post(body)
    request = Net::HTTP::Post.new(ENDPOINT)
    request['Authorization'] = "Bearer #{@api_key}"
    request['Content-Type'] = 'application/json'
    request.body = body
    Net::HTTP.start(ENDPOINT.host, ENDPOINT.port, use_ssl: true,
                    open_timeout: 5, read_timeout: 8, write_timeout: 5, max_retries: 0) do |http|
      http.request(request)
    end
  end

  def elapsed(started)
    (1000 * (Process.clock_gettime(Process::CLOCK_MONOTONIC) - started)).round
  end

  def failure(started, message)
    Result.new(choice: nil, probabilities: nil, milliseconds: elapsed(started), error: message)
  end
end
