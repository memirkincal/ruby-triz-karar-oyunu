# frozen_string_literal: true

require 'json'
require 'net/http'
require 'uri'

class DecisionClient
  Provider = Data.define(:name, :model_label, :endpoint, :model, :input_field, :key_env, :key_header)
  OPENROUTER = Provider.new('OpenRouter', 'Jev', URI('https://openrouter.ai/api/alpha/decisions').freeze,
                            'typesafe/jev-1.14', :state, 'OPENROUTER_API_KEY', 'Authorization')
  GEMINI = Provider.new('Google Gemini API', 'Gemini Decision 1',
                        URI('https://generativelanguage.googleapis.com/v1beta/decisions').freeze,
                        'gemini-decision-1', :input, 'GEMINI_API_KEY', 'x-goog-api-key')
  Result = Data.define(:choice, :probabilities, :milliseconds, :error)

  attr_reader :provider

  def self.from_env(env = ENV)
    gemini_key = env.fetch(GEMINI.key_env, '')
    return new(api_key: gemini_key, provider: GEMINI) unless gemini_key.strip.empty?

    openrouter_key = env.fetch(OPENROUTER.key_env, '')
    return new(api_key: openrouter_key) unless openrouter_key.strip.empty?

    raise ArgumentError, 'Google AI Studio için GEMINI_API_KEY veya OpenRouter için OPENROUTER_API_KEY tanımlayın.'
  end

  def initialize(api_key:, provider: OPENROUTER, transport: nil)
    raise ArgumentError, "#{provider.key_env} değerini ortam değişkenine ekleyin." if api_key.strip.empty?

    @api_key = api_key
    @provider = provider
    @transport = transport || method(:post)
  end

  def decide(state:, instructions:, options:)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    input = provider == GEMINI ? JSON.generate(state) : state
    payload = { model: provider.model, provider.input_field => input,
                questions: { decision: { type: 'choice', instructions: instructions, criteria: options } } }
    response = @transport.call(JSON.generate(payload))
    unless response.code == '200'
      return failure(started, "#{provider.name} isteği başarısız (HTTP #{response.code}).")
    end

    answer = JSON.parse(response.body).dig('answers', 'decision')
    unless valid?(answer, options)
      return failure(started, "#{provider.name} yanıtı geçerli bir karar dağılımı içermiyor.")
    end

    Result.new(choice: answer.fetch('choice'), probabilities: answer.fetch('probabilities').freeze,
               milliseconds: elapsed(started), error: nil)
  rescue JSON::ParserError, TypeError, NoMethodError
    failure(started, "#{provider.name} yanıtı okunamadı.")
  rescue Net::OpenTimeout, Net::ReadTimeout, Net::WriteTimeout
    failure(started, "#{provider.name} bağlantısı zaman aşımına uğradı.")
  rescue SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError, Net::HTTPBadResponse
    failure(started, "#{provider.name} bağlantısı kurulamadı veya kesildi.")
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
    endpoint = provider.endpoint
    request = Net::HTTP::Post.new(endpoint)
    request[provider.key_header] = provider == OPENROUTER ? "Bearer #{@api_key}" : @api_key
    request['Content-Type'] = 'application/json'
    request.body = body
    Net::HTTP.start(endpoint.host, endpoint.port, use_ssl: true,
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
