# frozen_string_literal: true

RSpec::Matchers.define :have_radio_list do |label, selected: nil, options: nil, name: nil|
  match do |page|
    page = Capybara.string(actual) if page.is_a? String
    fieldset = page.find :fieldset, label
    expect(radios(fieldset, **{ name: }.compact).map { it.text(normalize_ws: true) }).to eq options if options
    expect(fieldset).to have_field selected, type: "radio", checked: true if selected
  rescue RSpec::Expectations::ExpectationNotMetError => e
    @failure_message = e.message
    false
  end

  failure_message do
    @failure_message
  end

  def radios(fieldset, **)
    fieldset.all(:field, type: "radio", **).map { it.find(:xpath, "./ancestor::label | //label[@for='#{it[:id]}']") }
  end
end
