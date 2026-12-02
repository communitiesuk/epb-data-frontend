module Controller
  class GuidanceController < Controller::BaseController
    get "/guidance" do
      status 200
      @back_link_href = request.referer || "/"
      @hide_guidance_text = true
      @page_title = "#{t('guidance.title')} – #{t('layout.body.govuk')}"

      erb :guidance
    end

    get "/guidance/data-dictionary" do
      status 200
      @back_link_href = request.referer || "/"
      @hide_guidance_text = true
      @page_title = "#{t('data_dictionary.title')} – #{t('layout.body.govuk')}"

      erb :'guidance_pages/data_dictionary'
    end

    get "/guidance/linking-certificates-to-recommendations" do
      status 200
      @back_link_href = request.referer || "/"
      @hide_guidance_text = true
      @page_title = "#{t('linking_certificates_to_recommendations.title')} – #{t('layout.body.govuk')}"

      erb :'guidance_pages/linking_certificates_to_recommendations'
    end

    get "/guidance/how-the-data-is-produced" do
      status 200
      @back_link_href = request.referer || "/"
      @hide_guidance_text = true
      @page_title = "#{t('how_the_data_is_produced.title')} – #{t('layout.body.govuk')}"

      erb :'guidance_pages/how_the_data_is_produced'
    end

    get "/guidance/changes-to-the-format-and-methodology" do
      status 200
      @back_link_href = request.referer || "/"
      @hide_guidance_text = true
      @page_title = "#{t('changes_to_the_format_and_methodology.title')} – #{t('layout.body.govuk')}"

      erb :'guidance_pages/changes_to_the_format_and_methodology'
    end

    get "/guidance/licensing-restrictions" do
      status 200
      @back_link_href = request.referer || "/"
      @hide_guidance_text = true
      @page_title = "#{t('licensing_restrictions.title')} – #{t('layout.body.govuk')}"

      erb :'guidance_pages/licensing_restrictions'
    end

    get "/guidance/data-protection-requirements" do
      status 200
      @back_link_href = request.referer || "/"
      @hide_guidance_text = true
      @page_title = "#{t('data_protection_requirements.title')} – #{t('layout.body.govuk')}"

      erb :'guidance_pages/data_protection_requirements'
    end

    get "/guidance/data-limitations" do
      status 200
      @back_link_href = request.referer || "/"
      @hide_guidance_text = true
      @page_title = "#{t('data_limitations.title')} – #{t('layout.body.govuk')}"

      erb :'guidance_pages/data_limitations'
    end

    get "/guidance/energy-certificate-data-apis" do
      # This page shows the API key so should not be cached
      status 200
      @back_link_href = request.referer || "/"
      @page_title = "#{t('energy_certificate_data_apis.title')} – #{t('layout.body.govuk')}"
      get_user_info_use_case = @container.get_object(:get_user_info_use_case)

      # Even if the user is logged in, the `user_id` may be missing. Just check for
      # that value to be valid.
      user_id = Helper::Session.get_session_value(session, :user_id)
      user_info = user_id.nil? ? {} : get_user_info_use_case.execute(user_id)
      valid_user_info = user_info != {}

      erb :'guidance_pages/energy_certificate_data_apis', locals: { valid_user_info:, user_info: }
    end

    get "/guidance/unique-property-reference-numbers" do
      @back_link_href = request.referer || "/"
      @hide_guidance_text = true
      @page_title = "#{t('unique_property_reference_numbers.title')} – #{t('layout.body.govuk')}"

      erb :'guidance_pages/unique_property_reference_numbers'
    end
  end
end
