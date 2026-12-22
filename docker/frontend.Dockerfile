FROM node:24-alpine AS build
WORKDIR /build
COPY --from=frontend_source /package.json /package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY --from=frontend_source /angular.json /tsconfig.json /tsconfig.app.json ./
COPY --from=frontend_source /public/ public/
COPY --from=frontend_source /src/ src/
RUN sed -i "s|http://localhost:8080||g; s|http://localhost:9090||g" src/environments/environment*.ts \
    && npm run build -- --configuration development --source-map=false --output-path=/build/dist

FROM nginx:stable-alpine
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /build/dist/browser/ /usr/share/nginx/html/
