import os
import logging
import snowflake.connector
from dotenv import load_dotenv
from cryptography.hazmat.primitives import serialization

logger = logging.getLogger(__name__)

# Load .env for local development only
load_dotenv(dotenv_path=os.path.join(os.path.dirname(__file__), ".env"))

REQUIRED_ENV_VARS = [
    "SNOWFLAKE_USER",
    "SNOWFLAKE_ACCOUNT",
    "SNOWFLAKE_ROLE",
    "SNOWFLAKE_WAREHOUSE",
    "SNOWFLAKE_DATABASE",
    "SNOWFLAKE_SCHEMA",
]

def _validate_env_vars():
    missing = [v for v in REQUIRED_ENV_VARS if not os.getenv(v)]
    if missing:
        raise EnvironmentError(
            f"Missing required env vars: {', '.join(missing)}"
        )

def _load_private_key():
    key_content = os.getenv("SNOWFLAKE_PRIVATE_KEY")
    key_path = os.getenv("SNOWFLAKE_PRIVATE_KEY_PATH")

    try:
        if key_content:
            logger.info("Loading Snowflake private key from environment variable")
            p_key = serialization.load_pem_private_key(
                key_content.encode("utf-8"),
                password=None,
            )

        elif key_path:
            logger.info("Loading Snowflake private key from file")
            if not os.path.exists(key_path):
                raise FileNotFoundError(
                    f"Private key file not found: {key_path}"
                )
            with open(key_path, "rb") as f:
                p_key = serialization.load_pem_private_key(
                    f.read(),
                    password=None,
                )

        else:
            raise EnvironmentError(
                "Either SNOWFLAKE_PRIVATE_KEY or SNOWFLAKE_PRIVATE_KEY_PATH must be set"
            )

        return p_key.private_bytes(
            encoding=serialization.Encoding.DER,
            format=serialization.PrivateFormat.PKCS8,
            encryption_algorithm=serialization.NoEncryption(),
        )

    except Exception:
        logger.exception("Failed to load Snowflake private key.")
        raise


def get_snowflake_connection():
    _validate_env_vars()
    private_key_bytes = _load_private_key()

    try:
        conn = snowflake.connector.connect(
            user=os.getenv("SNOWFLAKE_USER"),
            account=os.getenv("SNOWFLAKE_ACCOUNT"),
            private_key=private_key_bytes,
            warehouse=os.getenv("SNOWFLAKE_WAREHOUSE"),
            database=os.getenv("SNOWFLAKE_DATABASE"),
            schema=os.getenv("SNOWFLAKE_SCHEMA"),
            role=os.getenv("SNOWFLAKE_ROLE"),
        )
        logger.info("Snowflake connection established using key-pair authentication")
        return conn

    except Exception:
        logger.exception("Failed to establish Snowflake connection")
        raise
