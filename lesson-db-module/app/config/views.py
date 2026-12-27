import os

from django.db import connection
from django.http import HttpRequest, JsonResponse


def index(request: HttpRequest) -> JsonResponse:
    with connection.cursor() as cursor:
        cursor.execute("SELECT version()")
        db_version = cursor.fetchone()[0]
    return JsonResponse(
        {
            "status": "ok",
            "version": os.getenv("APP_VERSION", "dev"),
            "database": db_version,
        }
    )
