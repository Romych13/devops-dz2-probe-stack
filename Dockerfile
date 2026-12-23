FROM python:3.12-alpine AS build
WORKDIR /app

RUN apk add --no-cache build-base postgresql-dev mariadb-connector-c-dev pkgconf
COPY requirements.txt .
RUN python -m venv /venv \
    && /venv/bin/pip install --no-cache-dir -r requirements.txt

FROM python:3.12-alpine
WORKDIR /app

RUN apk add --no-cache libpq mariadb-connector-c
COPY --from=build /venv /venv
ENV PATH="/venv/bin:$PATH" \
    PYTHONDONTWRITEBYTECODE=1

COPY app.py .
ARG VERSION=5.0
RUN printf '%s\n' "$VERSION" > /app/VERSION

EXPOSE 5005
STOPSIGNAL SIGINT
CMD ["python", "app.py"]
