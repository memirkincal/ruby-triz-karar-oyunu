# frozen_string_literal: true

class ReportCard
  Entry = Data.define(:stage, :options, :selection, :decision, :warning)

  def self.penalty(probabilities, selection)
    ((probabilities.values.max - probabilities.fetch(selection)) * 10).round
  end

  def initialize(output, model_label:)
    @output = output
    @model_label = model_label
  end

  def print(entries)
    @output.puts "\n#{heading('KARNE')}"
    @output.puts "Aşama | Sen | En güçlü iki aday (#{@model_label}) | Ceza | API"
    total = 0
    scored = 0
    entries.each do |entry|
      decision = entry.decision
      penalty = '—'
      if decision.probabilities && !entry.warning
        penalty = self.class.penalty(decision.probabilities, entry.selection)
        total += penalty
        scored += 1
      end
      ranked = decision.probabilities&.sort_by do |option, probability|
        [-probability, option == decision.choice ? 0 : 1, option]
      end
      top_two = ranked&.first(2)&.map { |option, p| "#{label(entry, option)} %#{format('%.1f', p * 100)}" }
      @output.puts [entry.stage, label(entry, entry.selection), top_two&.join(' / ') || '—',
                    penalty, "#{decision.milliseconds} ms"].join(' | ')
      @output.puts "  Uyarı — #{entry.warning}" if entry.warning
    end
    @output.puts "Toplam ceza #{total} / #{10 * scored} (#{scored} puanlanan aşama)" if scored.positive?
    @output.puts 'Rozet: Tam Uyum' if scored == 3 && total.zero?
    @output.puts 'OpenRouter karşılaştırması (60 destek talebi, yayımlanmış medyan): Jev 1.13 194 ms | GPT Luna 1.106 ms | Claude Opus 1.957 ms'
  end

  private

  def label(entry, option)
    entry.options.fetch(option).split(':', 2).first
  end

  def heading(text)
    @output.tty? && !ENV.key?('NO_COLOR') ? "\e[1;36m#{text}\e[0m" : text
  end
end
