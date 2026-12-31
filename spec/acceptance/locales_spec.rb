# frozen_string_literal: true

describe "Acceptance::Locales" do
  include RSpecFrontendServiceMixin

  it "shows Welsh: when lang=cy" do
    get "/?lang=cy"
    expect(last_response.body).to include("Cael data perfformiad ynni adeiladau")
  end

  it "does not show Welsh: when lang=en" do
    get "/?lang=en"
    expect(last_response.body).not_to include("Cael data perfformiad ynni adeiladau")
  end
end
