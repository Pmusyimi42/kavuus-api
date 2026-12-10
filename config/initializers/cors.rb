# Be sure to restart your server when you modify this file.

Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins(
      "https://app.kavuus.co.ke",
      "http://localhost:5173"
    )

    resource "*",
      headers: %w[Accept Content-Type X-CSRF-Token],
      methods: %i[get post put patch delete options head],
      credentials: true
  end
end
