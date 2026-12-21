# Single-module Maven project. For multi-module builds, copy every module
# and point the COPY --from=build line at the right target/ folder.
FROM maven:3.10.2-eclipse-temurin-27 AS build
WORKDIR /app
COPY pom.xml .
COPY src ./src
# Tests already ran in the pipeline
RUN mvn -B -DskipTests package

FROM eclipse-temurin:21-jre-alpine
# Patch OS packages newer than the base image
RUN apk upgrade --no-cache \
  && addgroup -S app && adduser -S -G app -u 10001 app
WORKDIR /app
COPY --from=build --chown=app:app /app/target/*.jar app.jar
USER 10001
EXPOSE 8080
HEALTHCHECK --start-period=60s CMD nc -z 127.0.0.1 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
