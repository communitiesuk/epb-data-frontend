# frozen_string_literal: true

module Controller
  class AccountController < Controller::BaseController
    before "/account*" do
      next if request.path_info == "/account-deleted"

      not_found unless Helper::Toggles.enabled?("data-frontend-new-account-page")
    end

    get "/account", api_authentication: true do
      erb :account
    end
  end
end
