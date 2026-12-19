# Web preview build for HAJJ 360 mobile (Flutter web). Runs on mock GM data unless API_BASE_URL is set at build time.
FROM debian:bookworm-slim AS build
ARG FLUTTER_VERSION=3.50.3
ARG API_BASE_URL=""
RUN apt-get update && apt-get install -y --no-install-recommends git curl ca-certificates unzip xz-utils zip libglu1-mesa && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git /flutter
ENV PATH="/flutter/bin:${PATH}"
ENV FLUTTER_SUPPRESS_ANALYTICS=true CI=true
RUN flutter config --no-analytics --enable-web && flutter --version
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
RUN flutter build web --release --pwa-strategy=none ${API_BASE_URL:+--dart-define=API_BASE_URL=$API_BASE_URL}

FROM nginx:alpine
COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/build/web /usr/share/nginx/html
