defmodule MilkywayApiWeb.Router do
  use MilkywayApiWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
    plug MilkywayApiWeb.Plugs.CORS
  end

  pipeline :api_auth do
    plug MilkywayApiWeb.UserAuth, :fetch_current_user
  end

  pipeline :api_spec do
    plug OpenApiSpex.Plug.PutApiSpec, module: MilkywayApiWeb.ApiSpec
  end

  pipeline :require_auth do
    plug MilkywayApiWeb.Plugs.RequireAuth
  end

  scope "/api" do
    pipe_through [:api, :api_spec]
    get "/openapi", OpenApiSpex.Plug.RenderSpec, []
  end

  scope "/" do
    get "/swaggerui", OpenApiSpex.Plug.SwaggerUI, path: "/api/openapi"
  end

  scope "/api", MilkywayApiWeb do
    pipe_through [:api, :api_spec]

    options "/*path", CORSController, :preflight

    post "/login", UserController, :login
    post "/auth/login", UserController, :login

    get "/categories", CategoriesController, :index
    get "/categories/:id", CategoriesController, :show
    get "/genders", GenderController, :index
    get "/genders/:id", GenderController, :show
    get "/groups", GroupsController, :index
    get "/groups/:id", GroupsController, :show
    get "/member_data", MemberDataController, :index
    get "/member_data/:id", MemberDataController, :show
    get "/products", ProductController, :index
    get "/products/:id", ProductController, :show
  end

  scope "/api", MilkywayApiWeb do
    pipe_through [:api, :api_spec, :api_auth, :require_auth]

    get "/members", MembersController, :index
    get "/members/:id", MembersController, :show
    post "/members", MembersController, :create
    put "/members/:id", MembersController, :update
    delete "/members/:id", MembersController, :delete
  end

  scope "/api", MilkywayApiWeb do
    pipe_through [:api, :api_spec, :api_auth]

    get "/users", UserController, :index
    get "/users/:id", UserController, :show
    post "/users", UserController, :create
    patch "/users/:id", UserController, :update
    delete "/users/:id", UserController, :delete

    post "/products", ProductController, :create
    patch "/products/:id", ProductController, :update
    delete "/products/:id", ProductController, :delete
    get "/products/:id/members", ProductController, :members

    get "/registration", RegistrationController, :index
    post "/registration/:id", RegistrationController, :create
    delete "/registration/:id", RegistrationController, :delete
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:milkyway_api, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]

      live_dashboard "/dashboard", metrics: MilkywayApiWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
