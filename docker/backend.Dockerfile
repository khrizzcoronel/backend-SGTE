FROM eclipse-temurin:25-jdk AS build
WORKDIR /build
COPY pom.xml /mvnw ./
COPY .mvn/ .mvn/
COPY src/main/java/ src/main/java/
COPY src/main/resources/prompts/ src/main/resources/prompts/
COPY src/main/resources/application.example.properties ./application.properties
COPY docker/DemoBlobSetup.java src/main/java/com/app/backend/config/DemoBlobSetup.java
RUN sed -i 's/\r$//' mvnw && chmod +x mvnw \
    && ./mvnw -B -DskipTests package

FROM eclipse-temurin:25-jre-alpine
WORKDIR /app
COPY --from=build /build/target/*.jar app.jar
COPY --from=build /build/application.properties config/application.properties
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
