class ApiError(Exception):
    def __init__(self, status, code, message, *, errors=None, headers=None):
        super().__init__(message)
        self.status = status
        self.payload = {"code": code, "message": message}
        if errors:
            self.payload["errors"] = errors
        self.headers = headers


def invalid_field(name, message, code="INVALID_FIELDS"):
    return ApiError(422, code, message, errors={name: [message]})


def not_found(message):
    return ApiError(404, "NOT_FOUND", message)
