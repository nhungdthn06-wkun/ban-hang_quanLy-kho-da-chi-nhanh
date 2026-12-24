# Stage 1: Build Spring Boot JAR with Maven Wrapper (Java 21)
FROM eclipse-temurin:21-jdk-jammy AS builder
WORKDIR /build

COPY app/mvnw app/pom.xml ./
COPY app/.mvn ./.mvn
RUN chmod +x mvnw && ./mvnw dependency:go-offline -B

COPY app/src ./src
RUN ./mvnw package -DskipTests -B

# Stage 2: Lightweight JRE 21 Runtime
FROM eclipse-temurin:21-jre-jammy
WORKDIR /app

COPY --from=builder /build/target/*.jar /app/app.jar
COPY database /app/database

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
