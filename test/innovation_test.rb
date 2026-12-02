# frozen_string_literal: true

require 'minitest/autorun'
require 'stringio'
$LOAD_PATH.unshift(File.join(Dir.pwd, 'lib'))
require 'cli'
require 'decision_client'

class InnovationTest < Minitest::Test
  class ScriptedInput < StringIO
    attr_accessor :before_read

    def gets
      before_read&.call
      super
    end
  end

  def test_matrix_covers_every_distinct_pair
    assert_equal Triz::PROBLEMS.keys, Triz::MATRIX.keys
    Triz::PROBLEMS.each_key do |problem|
      impacts = Triz::PROBLEMS.keys - [problem]
      assert_equal impacts, Triz::MATRIX.fetch(problem).keys
      impacts.each do |impact|
        options = Triz.solutions(problem, impact)
        assert_operator (options.keys - Triz::ABSTENTIONS.keys).size, :>=, 2
        assert_equal %w[other none], options.keys.last(2)
      end
    end
  end

  def test_penalty_uses_probability_difference
    probabilities = { 'a' => 0.8, 'b' => 0.15, 'c' => 0.05 }
    assert_equal 0, ReportCard.penalty(probabilities, 'a')
    assert_equal 7, ReportCard.penalty(probabilities, 'b')
    assert_equal 10, ReportCard.penalty({ 'a' => 1, 'b' => 0 }, 'b')
  end

  def test_two_rounds_share_choices_and_hide_model_results_until_the_report
    calls = Queue.new
    transport = lambda do |body|
      request = JSON.parse(body)
      calls << request
      chosen = request.fetch('questions').fetch('decision').fetch('criteria').keys.first
      response_for(request, chosen)
    end
    client = DecisionClient.new(api_key: 'test-only', transport: transport)
    output = StringIO.new
    input = ScriptedInput.new("1\n1\n1\n2\ne\n2\n4\n3\n2\nh\n")
    requests = []
    input.before_read = lambda do
      next unless output.string.end_with?('Seçiminiz (q: çıkış) > ')

      # The model must already be able to answer while the CLI is reading input.
      requests << calls.pop(timeout: 2)
      refute_nil requests.last
      assert_equal output.string.scan('Yeni tur?').size, output.string.scan('KARNE').size
      refute_match(/%100\.0/, output.string.split(/Yeni tur\?/).last)
    end

    assert_equal 0, InnovationCLI.new(client: client, input: input, output: output).run
    assert_equal 6, requests.size
    assert_equal Triz::PROBLEMS.merge(Triz::ABSTENTIONS), requests.first.dig('questions', 'decision', 'criteria')
    assert_equal Triz.solutions('latency', 'resources'), requests[2].dig('questions', 'decision', 'criteria')
    assert_equal Triz.solutions('review', 'reliability'), requests[5].dig('questions', 'decision', 'criteria')
    assert_equal 2, output.string.scan('KARNE').size
    assert_includes output.string, 'Seçtiğiniz TRIZ adayı — Akış halinde işleme'
    assert_includes output.string, 'Seçtiğiniz TRIZ adayı — Kademeli doğrulama'
    assert_includes output.string, 'Jev 1.13 194 ms'
    refute_includes output.string, "\e["
  end

  def test_other_and_none_end_the_round_for_either_party
    [%w[6 latency Siz], %w[7 latency Siz], %w[1 other Jev], %w[1 none Jev]].each do |number, model_choice, actor|
      called = 0
      output = play("1\n#{number}\nh\n") do |body|
        called += 1
        response_for(JSON.parse(body), model_choice)
      end
      assert_equal 1, called
      assert_includes output, "Uyarı — #{actor}:"
      assert_includes output, 'Yeni tur?'
      refute_includes output, 'Toplam ceza'
      refute_includes output, 'Seçtiğiniz TRIZ adayı'
    end
  end

  def test_client_rejects_missing_extra_out_of_range_and_incorrect_probabilities
    [
      { 'a' => 1 }, { 'a' => 1, 'b' => 0, 'unexpected' => 0 },
      { 'a' => 1.1, 'b' => -0.1 }, { 'a' => 0.7, 'b' => 0 }, { 'a' => 0.1, 'b' => 0.9 }
    ].each do |probabilities|
      transport = ->(_) { http(answer('a', probabilities)) }
      result = DecisionClient.new(api_key: 'test-only', transport: transport)
                             .decide(state: 'test', instructions: 'Seç', options: { 'a' => 'A', 'b' => 'B' })
      assert_nil result.probabilities
      assert_match(/geçerli bir karar/, result.error)
    end
  end

  def test_gemini_uses_native_decisions_payload_and_labels_its_report
    state = { 'intent' => InnovationCLI::SCENARIOS.fetch('1') }
    transport = lambda do |body|
      request = JSON.parse(body)
      assert_equal 'gemini-decision-1', request.fetch('model')
      assert_equal state, JSON.parse(request.fetch('input'))
      refute request.key?('state')
      assert_equal 'choice', request.dig('questions', 'decision', 'type')
      response_for(request, 'none')
    end
    client = DecisionClient.new(api_key: 'test-only', provider: DecisionClient::GEMINI, transport: transport)
    output = StringIO.new
    InnovationCLI.new(client: client, input: StringIO.new("1\n1\nh\n"), output: output).run
    assert_includes output.string, 'En güçlü iki aday (Gemini Decision 1)'
    assert_includes output.string, 'Uyarı — Gemini Decision 1:'
    refute_includes output.string, 'Seçtiğiniz TRIZ adayı'
  end

  def test_provider_selection_prefers_gemini_and_accepts_an_openrouter_key
    env = { 'GEMINI_API_KEY' => 'gemini-test', 'OPENROUTER_API_KEY' => 'openrouter-test' }
    assert_equal DecisionClient::GEMINI, DecisionClient.from_env(env).provider
    assert_equal DecisionClient::OPENROUTER, DecisionClient.from_env(env.merge('GEMINI_API_KEY' => '')).provider
    assert_raises(ArgumentError) { DecisionClient.from_env({}) }
  end

  def test_invalid_response_and_timeout_leave_round_unscored
    invalid = play("1\n1\nh\n") { http(answer('unknown', { 'unknown' => 1 })) }
    assert_includes invalid, 'geçerli bir karar dağılımı içermiyor'
    refute_includes invalid, 'Toplam ceza'

    timeout = play("1\n1\nh\n") { raise Net::ReadTimeout }
    assert_includes timeout, 'zaman aşımına uğradı'
    refute_includes timeout, 'Toplam ceza'
  end

  private

  def play(input, &transport)
    output = StringIO.new
    client = DecisionClient.new(api_key: 'test-only', transport: transport)
    InnovationCLI.new(client: client, input: StringIO.new(input), output: output).run
    output.string
  end

  def response_for(request, chosen)
    options = request.dig('questions', 'decision', 'criteria')
    http(answer(chosen, options.transform_values { 0 }.merge(chosen => 1)))
  end

  def answer(choice, probabilities)
    { answers: { decision: { type: 'choice', choice: choice, probabilities: probabilities } } }
  end

  def http(payload)
    Struct.new(:code, :body).new('200', JSON.generate(payload))
  end
end
