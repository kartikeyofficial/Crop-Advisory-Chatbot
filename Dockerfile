# ==========================================
# Stage 1: Build Angular Frontend UI
# ==========================================
FROM node:24-alpine AS ui-builder

WORKDIR /app/ui
COPY crop-advisory-ui/package.json crop-advisory-ui/package-lock.json ./
RUN npm ci

COPY crop-advisory-ui/ .
RUN npm run build

# ==========================================
# Stage 2: Build Spring Boot Backend
# (with Angular UI static assets bundled)
# ==========================================
FROM maven:3.9-eclipse-temurin-25-alpine AS backend-builder

WORKDIR /app/backend

# Copy Maven descriptor and cache dependencies
COPY crop-advisory-backend/pom.xml .
RUN mvn dependency:go-offline -B

# Copy backend source code
COPY crop-advisory-backend/src ./src

# Bundle built Angular frontend into Spring Boot static resources
COPY --from=ui-builder /app/ui/dist/crop-advisory-ui/browser ./src/main/resources/static/

# Package executable Spring Boot jar
RUN mvn clean package -DskipTests && \
    cp $(ls -1 target/*.jar | grep -v '\.original$') /app/app.jar

# ==========================================
# Stage 3: Runtime
# ==========================================
FROM eclipse-temurin:25-jre-alpine



WORKDIR /app

COPY --from=backend-builder /app/app.jar app.jar





EXPOSE 8080



ENTRYPOINT ["java", "-jar", "app.jar"]
