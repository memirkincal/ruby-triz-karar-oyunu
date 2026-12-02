# frozen_string_literal: true

# RubyInstaller, Türkçe karakterli proje yolunda require_relative yolunu bozabilir.
$LOAD_PATH.unshift(File.join(Dir.pwd, 'lib'))
require 'cli'
require 'decision_client'

if $PROGRAM_NAME == __FILE__
  begin
    client = DecisionClient.new(api_key: ENV.fetch('OPENROUTER_API_KEY', ''))
    exit InnovationCLI.new(client: client).run
  rescue ArgumentError => error
    warn error.message
    exit 1
  rescue Interrupt
    warn "\nOturum sonlandırıldı."
    exit 130
  end
end
