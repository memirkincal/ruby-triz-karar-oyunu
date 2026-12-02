# frozen_string_literal: true

require 'triz'
require 'report_card'

class InnovationCLI
  SCENARIOS = {
    '1' => 'Yavaş API — Ürün listeleme uç noktamız yavaş. Sonuçları önbelleğe almak yanıtı hızlandırabilir ama bellek bütçemiz dar.',
    '2' => 'AI destekli kod inceleme — AI ile daha çok PR üretiyoruz ve inceleme kuyruğu büyüyor. İncelemeyi hızlandırırken üretim hatalarını artırmak istemiyoruz.'
  }.freeze
  ABSTAIN_INSTRUCTION = 'Açıkça başka bir seçenek gerekiyorsa other, bilgi yetersizse veya geçerli aday yoksa none seç.'

  def initialize(client:, input: $stdin, output: $stdout)
    @client = client
    @input = input
    @output = output
  end

  def run
    @output.puts 'TRIZ Karar Oyunu — Yazılım Mühendisliği için Yenilik Algoritması'
    @output.puts "Karar modeli: #{@client.provider.model_label} (#{@client.provider.name}). Senaryo metni bu sağlayıcıya gönderilir."
    loop do
      intent = read_intent
      break unless intent

      entries = play(intent)
      break unless entries

      ReportCard.new(@output, model_label: @client.provider.model_label).print(entries)
      if entries.size == 3 && !entries.last.warning
        @output.puts "Seçtiğiniz TRIZ adayı — #{entries.last.options.fetch(entries.last.selection)}"
      end
      break unless ask('Yeni tur? (e/H)')&.downcase == 'e'
    end
    0
  end

  private

  def read_intent
    @output.puts "\n1. Niyet"
    SCENARIOS.each { |number, scenario| @output.puts "  #{number}. #{scenario}" }
    loop do
      text = ask('Örnek numarasını girin veya kendi probleminizi yazın. (q: çıkış)')
      return if text.nil? || text.downcase == 'q'
      return SCENARIOS.fetch(text, text) unless text.empty?

      @output.puts 'Bir problem yazın veya örnek seçin.'
    end
  end

  def play(intent)
    entries = []
    state = { intent: intent }
    problem = choose('2. Problem', 'Hangi özellik iyileştirilmek isteniyor?', state, Triz::PROBLEMS.merge(Triz::ABSTENTIONS))
    return unless problem

    entries << problem
    return entries if problem.warning

    state = state.merge(improvement: Triz::PROBLEMS.fetch(problem.selection))
    impacts = Triz::PROBLEMS.reject { |option, _| option == problem.selection }.merge(Triz::ABSTENTIONS)
    impact = choose('3. Çelişki', 'Bu iyileştirme hangi diğer özelliği bozabilir?', state, impacts)
    return unless impact

    entries << impact
    return entries if impact.warning

    state = state.merge(negative_impact: Triz::PROBLEMS.fetch(impact.selection))
    solutions = Triz.solutions(problem.selection, impact.selection)
    solution = choose('3. TRIZ çözümü', 'Hangi yaklaşım olumsuz etkiyi sınırlarken hedef özelliği iyileştirir?', state, solutions)
    return unless solution

    entries << solution
  end

  def choose(stage, question, state, options)
    @output.puts "\n#{stage} — #{question}"
    options.values.each_with_index { |description, index| @output.puts "  #{index + 1}. #{description}" }
    pending = Thread.new do
      @client.decide(state: state, instructions: "#{question} #{ABSTAIN_INSTRUCTION}", options: options)
    end
    selection = read_selection(options.keys)
    return unless selection

    decision = pending.value
    warning = decision.error
    if !warning && [selection, decision.choice].any? { |choice| Triz::ABSTENTIONS.key?(choice) }
      reasons = []
      reasons << "Siz: #{options.fetch(selection).split(':', 2).first}" if Triz::ABSTENTIONS.key?(selection)
      reasons << "#{@client.provider.model_label}: #{options.fetch(decision.choice).split(':', 2).first}" if Triz::ABSTENTIONS.key?(decision.choice)
      warning = "#{reasons.join(' / ')}. Bu turda çözüm önerisi verilmedi."
    end
    ReportCard::Entry.new(stage: stage, options: options, selection: selection, decision: decision, warning: warning)
  ensure
    pending&.kill if pending&.alive?
  end

  def read_selection(keys)
    loop do
      value = ask('Seçiminiz (q: çıkış)')
      return if value.nil? || value.downcase == 'q'
      return keys.fetch(value.to_i - 1) if value.match?(/\A[1-9][0-9]*\z/) && value.to_i <= keys.size

      @output.puts "1 ile #{keys.size} arasında bir sayı girin."
    end
  end

  def ask(prompt)
    @output.print "#{prompt} > "
    @output.flush
    @input.gets&.strip
  end
end
