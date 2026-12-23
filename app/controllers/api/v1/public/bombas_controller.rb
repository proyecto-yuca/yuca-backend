module Api
  module V1
    module Public
      class BombasController < ::ApplicationController
        def show
          finca = Finca.find(params[:finca_id])
          render json: {
            iot_enabled: finca.iot_enabled,
            updated_at: finca.updated_at.iso8601
          }
        rescue ActiveRecord::RecordNotFound
          render json: { error: "Finca no encontrada" }, status: :not_found
        end
      end
    end
  end
end
