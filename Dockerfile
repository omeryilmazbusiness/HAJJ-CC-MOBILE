# Web preview build for HAJJ 360 mobile (Flutter web). Runs on mock GM data unless API_BASE_URL is set at build time.
FROM ghcr.io/cirruslabs/flutter:3.50.3 AS build
ARG API_BASE_URL=""
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
RUN flutter build web --release --pwa-strategy=none ${API_BASE_URL:+--dart-define=API_BASE_URL=$API_BASE_URL}

FROM nginx:alpine
COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/build/web /usr/share/nginx/html
