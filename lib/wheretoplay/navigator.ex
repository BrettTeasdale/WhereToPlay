defmodule Wheretoplay.Navigator do
  @moduledoc """
  The Market Opportunity Navigator from "Where to Play" by Marc Gruber and
  Sharon Tal, one project per run through its three worksheets.

  Worksheet 1 lists a venture's abilities, the applications they allow and
  the customers who may need them; an application with a customer is a market
  opportunity. Worksheet 2 rates each opportunity's potential and challenge,
  once as a preliminary assessment and again after customer research.
  Worksheet 3 picks a primary opportunity and sorts the others into backup
  and growth options.
  """
  use Ash.Domain, otp_app: :wheretoplay, extensions: [AshPhoenix]

  resources do
    resource Wheretoplay.Navigator.Project do
      define :list_projects, action: :list
      define :get_project, action: :read, get_by: [:id]
      define :get_workspace, action: :workspace, get_by: [:id]
      define :create_project, action: :create
      define :update_project, action: :update
      define :delete_project, action: :destroy
    end

    resource Wheretoplay.Navigator.Ability do
      define :get_ability, action: :read, get_by: [:id]
      define :create_ability, action: :create
      define :update_ability, action: :update
      define :delete_ability, action: :destroy
    end

    resource Wheretoplay.Navigator.Application do
      define :get_application, action: :read, get_by: [:id]
      define :create_application, action: :create
      define :update_application, action: :update
      define :delete_application, action: :destroy
    end

    resource Wheretoplay.Navigator.Customer do
      define :get_customer, action: :read, get_by: [:id]
      define :create_customer, action: :create
      define :create_segment, action: :create_segment
      define :update_customer, action: :update
      define :delete_customer, action: :destroy
    end

    resource Wheretoplay.Navigator.Opportunity do
      define :get_opportunity, action: :read, get_by: [:id]
      define :add_to_set, action: :add_to_set, args: [:customer_id]
      define :assess_opportunity, action: :assess
      define :make_primary, action: :make_primary
      define :remove_from_set, action: :destroy
    end

    resource Wheretoplay.Navigator.Assessment do
      define :get_assessment, action: :read, get_by: [:opportunity_id, :stage]
      define :start_assessment, action: :start
      define :rate_assessment, action: :rate
      define :start_from_preliminary, action: :start_from_preliminary
    end
  end
end
