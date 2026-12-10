# frozen_string_literal: true

shared_examples "opt-out layout" do
  it "does not show a link to the account page" do
    expect(last_response.body).to have_no_link "My account"
  end

  it "does not show the service navigation link" do
    expect(last_response.body).to have_no_link "Get energy performance of buildings data"
  end

  it "does not show the sign out button" do
    expect(last_response.body).to have_no_button "Sign out"
  end

  it "does not show the one gov account page link" do
    expect(last_response.body).to have_no_link "GOV.UK One Login"
  end
end
