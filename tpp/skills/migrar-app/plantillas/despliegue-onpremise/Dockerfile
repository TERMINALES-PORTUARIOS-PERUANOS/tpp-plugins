# Sistema de Gestión de Contratos TPP · imagen de aplicación (Angular + Spring Boot)
# Etapa 1: compila el frontend Angular
FROM node:22-alpine AS web
WORKDIR /web
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY frontend/ ./
# Ambiente de MyTPP del que se abre Contratos (TPP_FRONT_AMBIENTE en .env): produccion | desa
ARG FRONT_AMBIENTE=produccion
RUN case "$FRONT_AMBIENTE" in \
      produccion) CONFIG=production ;; \
      desa) CONFIG=production,desa ;; \
      *) echo "TPP_FRONT_AMBIENTE no válido: '$FRONT_AMBIENTE' (use produccion o desa)"; exit 1 ;; \
    esac && npx ng build --configuration "$CONFIG"

# Etapa 2: compila el backend Java e incorpora el frontend como recursos estáticos
FROM maven:3.9-eclipse-temurin-21 AS api
WORKDIR /api
COPY backend/pom.xml ./
RUN mvn -q -B dependency:go-offline
COPY backend/src ./src
COPY --from=web /web/dist/frontend/browser/ ./src/main/resources/static/
# Para ejecutar también las pruebas automáticas: docker compose build --build-arg PRUEBAS=true
ARG PRUEBAS=false
RUN if [ "$PRUEBAS" = "true" ]; then mvn -q -B package; else mvn -q -B -DskipTests package; fi

# Etapa 3: imagen de ejecución mínima, sin herramientas de compilación y con usuario sin privilegios
FROM eclipse-temurin:21-jre-alpine
RUN apk add --no-cache tzdata wget && addgroup -S tpp && adduser -S tpp -G tpp
ENV TZ=America/Lima \
    JAVA_OPTS="-XX:MaxRAMPercentage=75 -Duser.timezone=America/Lima -Dfile.encoding=UTF-8"
WORKDIR /app
COPY --from=api /api/target/tpp-contratos.jar app.jar
COPY instalador/docker/iniciar-app.sh /app/iniciar-app.sh
RUN sed -i 's/\r$//' /app/iniciar-app.sh && chmod 755 /app/iniciar-app.sh && mkdir -p /app/confianza
USER tpp
EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=5s --start-period=180s --retries=10 \
  CMD wget -qO- http://127.0.0.1:8080/actuator/health/liveness | grep -q '"UP"' || exit 1
ENTRYPOINT ["/app/iniciar-app.sh"]
