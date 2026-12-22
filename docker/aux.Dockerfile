FROM eclipse-temurin:25-jdk AS build
WORKDIR /build
COPY --from=aux_source /pom.xml /mvnw ./
COPY --from=aux_source /.mvn/ .mvn/
COPY --from=aux_source /src/main/java/ src/main/java/
COPY --from=aux_source /src/main/resources/application.example.properties ./application.properties
# Match the released Java 25-compatible Lombok version used by backend-SGTE.
RUN sed -i 's/\r$//' mvnw && chmod +x mvnw \
    && sed -i 's|<version>edge-SNAPSHOT</version>|<version>1.18.42</version>|' pom.xml \
    && ./mvnw -B -DskipTests package

FROM eclipse-temurin:25-jre-alpine
WORKDIR /app
COPY --from=build /build/target/*.jar app.jar
COPY --from=build /build/application.properties config/application.properties
EXPOSE 9090
ENTRYPOINT ["java", "-jar", "app.jar"]
