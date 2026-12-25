from flask import Flask
from config import Config
from app.data_store import data_source_info, get_table_counts
from app.routes.main import main_bp
from app.routes.tables import tables_bp
from app.routes.joins import joins_bp
from app.routes.views import views_bp
from app.routes.operations import operations_bp
from app.routes.sql_docs import sql_bp


def create_app(config_class=Config) -> Flask:
    app = Flask(__name__)
    app.config.from_object(config_class)

    @app.context_processor
    def inject_globals():
        counts = get_table_counts()
        info = data_source_info()
        return {
            "all_tables": counts,
            "total_records": sum(c["total"] for c in counts),
            "db_info": info,
            "db_connected": info["connected"],
            "vault_api_url": app.config["VAULT_API_URL"],
        }

    app.register_blueprint(main_bp)
    app.register_blueprint(tables_bp)
    app.register_blueprint(joins_bp)
    app.register_blueprint(views_bp)
    app.register_blueprint(operations_bp)
    app.register_blueprint(sql_bp)

    return app
