module Helper
  class Onelogin
    def self.get_authorize_request(client_id, aud, state, nonce, redirect_uri)
      {
        aud: aud,
        iss: client_id,
        response_type: "code",
        client_id: client_id,
        redirect_uri: redirect_uri,
        scope: "openid email",
        state: state,
        nonce: nonce,
        vtr: '["Cl.Cm"]',
        ui_locales: "en",
      }
    end

    def self.get_jwt_assertion_body(client_id, aud, jti)
      {
        aud: aud,
        iss: client_id,
        sub: client_id,
        exp: Time.now.to_i + (5 * 60),
        jti: jti,
        iat: Time.now.to_i,
      }
    end

    def self.sign_jwt(jwt_body)
      tls_keys = ENV.fetch("ONELOGIN_TLS_KEYS")
      private_key = extract_private_key(tls_keys)
      kid = extract_kid(tls_keys)

      # The algorithm is set in the one login admin tool
      JWT.encode(jwt_body, private_key, "RS256", { kid: kid })
    rescue KeyError
      raise
    rescue StandardError => e
      raise Errors::OneloginSigningError, "Failed to sign request: #{e.message}"
    end

    def self.validate_state_cookie(received_state, stored_state)
      if received_state != stored_state
        raise Errors::StateMismatch, "State mismatch. Expected #{stored_state}, got #{received_state}"
      end
    end

    def self.check_one_login_errors(params)
      if params[:error]
        case params[:error]
        when "access_denied"
          raise Errors::AccessDeniedError, "OneLogin callback: Access denied. Description: #{params[:error_description]}"
        when "login_required"
          raise Errors::LoginRequiredError, "OneLogin callback: Login required. Description: #{params[:error_description]}"
        else
          raise Errors::AuthenticationError, "OneLogin callback: Error received: #{params[:error]}. Description: #{params[:error_description]}"
        end
      end
    end

    def self.fetch_user_info(access_token:, use_case:)
      use_case.execute(access_token:)
    end

    def self.set_user_one_login_info(container:, session:, token_response_hash:, is_opt_out: false)
      access_token = token_response_hash["access_token"]
      id_token = token_response_hash["id_token"]
      use_case = container.get_object(:get_onelogin_user_info_use_case)
      user_info = Helper::Onelogin.fetch_user_info(access_token:, use_case:)
      user_id = is_opt_out ? nil : container.get_object(:get_user_id_use_case).execute(one_login_sub: user_info[:sub], email: user_info[:email])

      Helper::Session.set_session_value(session, :email_address, user_info[:email])
      Helper::Session.set_session_value(session, :id_token, id_token)
      Helper::Session.set_session_value(session, :user_id, user_id)
    end

    def self.extract_kid(tls_keys)
      onelogin_keys = JSON.parse(tls_keys)
      onelogin_keys["kid"]
    end

    def self.sign_out_url(id_token_hint:, post_logout_redirect_uri:, state: nil)
      host_url = URI("#{ENV['ONELOGIN_HOST_URL']}/logout")
      host_url.query = URI.encode_www_form({ id_token_hint:, post_logout_redirect_uri:, state: }.compact)
      host_url.to_s
    end

    private_class_method def self.extract_private_key(tls_keys)
      onelogin_keys = JSON.parse(tls_keys)
      private_key_pem = onelogin_keys["private_key"]
      OpenSSL::PKey::RSA.new(private_key_pem)
    end
  end
end
