import os
from flask import Flask
from config import Config
from app.data_store import data_source_info, get_table_counts
from app.routes.main import main_bp
from app.routes.tables import tables_bp
from app.routes.joins import joins_bp
from app.routes.views import views_bp
from app.routes.operations import operations_bp
from app.routes.sql_docs import sql_bp


def format_file_size(size_bytes) -> str:
    """Format byte counts into human-readable B, KB, or MB strings."""
    if size_bytes is None:
        return ""
    size = float(size_bytes)
    if size < 1024:
        return f"{int(size)} B"
    if size < 1024 * 1024:
        return f"{size / 1024:.1f} KB"
    return f"{size / (1024 * 1024):.2f} MB"


def create_app(config_class=Config) -> Flask:
    app = Flask(__name__)
    app.config.from_object(config_class)
    app.jinja_env.filters["format_file_size"] = format_file_size

    @app.context_processor
    def inject_globals():
        counts = get_table_counts()
        info = data_source_info()
        static_dir = os.path.join(app.root_path, "static")
        def asset_ver(rel_path: str) -> int:
            try:
                return int(os.path.getmtime(os.path.join(static_dir, rel_path)))
            except OSError:
                return 1
        return {
            "all_tables": counts,
            "total_records": sum(c["total"] for c in counts),
            "db_info": info,
            "db_connected": info["connected"],
            "vault_api_url": app.config["VAULT_API_URL"],
            "css_v": asset_ver("css/style.css"),
            "js_v": asset_ver("js/app.js"),
        }

    app.register_blueprint(main_bp)
    app.register_blueprint(tables_bp)
    app.register_blueprint(joins_bp)
    app.register_blueprint(views_bp)
    app.register_blueprint(operations_bp)
    app.register_blueprint(sql_bp)

    return app
