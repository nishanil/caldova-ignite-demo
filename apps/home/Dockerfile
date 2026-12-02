# escape=`

FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /workspace
COPY pom.xml .
RUN mvn -B dependency:go-offline
COPY src ./src
RUN mvn -B package

FROM eclipse-temurin:17-jre
RUN apt-get update `
    && apt-get install -y --no-install-recommends curl `
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /workspace/target/caldova-home-1.0.0-SNAPSHOT.jar app.jar
RUN useradd --system --uid 10001 --create-home caldova `
    && mkdir -p /var/caldova/home-photos `
    && chown -R caldova:caldova /app /var/caldova
USER 10001
EXPOSE 8081
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
