try:
    import bcrypt
except ImportError:
    bcrypt = None

def hash_password(plain_password: str) -> str:
    """Return plain password without hashing."""
    return plain_password

def check_password(plain_password: str, stored_password: str) -> bool:
    """
    Verify plain password against stored password.
    Supports both plain text passwords and existing bcrypt hashes seamlessly.
    """
    if not plain_password or not stored_password:
        return False

    # 1. Direct plain text match
    if plain_password == stored_password:
        return True

    # 2. Check if stored_password is a bcrypt hash ($2a$, $2b$, $2y$)
    if bcrypt and (stored_password.startswith('$2a$') or stored_password.startswith('$2b$') or stored_password.startswith('$2y$')):
        try:
            return bcrypt.checkpw(plain_password.encode('utf-8'), stored_password.encode('utf-8'))
        except Exception:
            pass

    return False

