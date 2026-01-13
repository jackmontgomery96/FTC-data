import os
import logging
import snowflake.connector
from dotenv import load_dotenv
from cryptography.hazmat.primitives import serialization

logger = logging.getLogger(__name__)
load_dotenv()

def get_snowflake_connection():
    private_key_path = os.getenv("SNOWFLAKE_PRIVATE_KEY_PATH")
    if not private_key_path or not os.path.exists(private_key_path):
        logger.error("Private key path is not set or does not exist.")
        raise FileNotFoundError("SNOWFLAKE_PRIVATE_KEY_PATH is not set or file does not exist.")

    try:
        with open(private_key_path, "rb") as key_file:
            p_key = serialization.load_pem_private_key(
                key_file.read(),
                password=None,
            )
        private_key_bytes = p_key.private_bytes(
            encoding=serialization.Encoding.DER,
            format=serialization.PrivateFormat.PKCS8,
            encryption_algorithm=serialization.NoEncryption(),
        )

        conn = snowflake.connector.connect(
            user=os.getenv("SNOWFLAKE_USER"),
            account=os.getenv("SNOWFLAKE_ACCOUNT"),
            private_key=private_key_bytes,
            warehouse=os.getenv("SNOWFLAKE_WAREHOUSE"),
            database=os.getenv("SNOWFLAKE_DATABASE"),
            schema=os.getenv("SNOWFLAKE_SCHEMA"),
            role=os.getenv("SNOWFLAKE_ROLE"),
        )
        logger.info("Snowflake connection established with key pair authentication.")
        return conn
    except Exception as e:
        logger.exception("Failed to establish Snowflake connection with key pair authentication.")
        raise