# Imagem do sistema para a nuvem (#49). O Render lê este arquivo e monta o sistema sozinho.
# São três etapas: gerar as telas, gerar o .jar e, por fim, uma imagem pequena só para rodar.

# 1) Telas em React -> src/main/resources/static
FROM node:20.18.1-alpine AS telas
WORKDIR /app/frontend
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

# 2) API Spring Boot + telas -> um único .jar
#    Os testes não rodam aqui: eles já rodam antes do merge (mvnw test) e deixariam o deploy lento.
FROM maven:3.9.9-eclipse-temurin-21 AS jar
WORKDIR /app
COPY pom.xml ./
RUN mvn -q dependency:go-offline
COPY src ./src
COPY --from=telas /app/src/main/resources/static ./src/main/resources/static
RUN mvn -q package -DskipTests

# 3) Só o Java e o .jar
FROM eclipse-temurin:21.0.5_11-jre-alpine
WORKDIR /app
COPY --from=jar /app/target/sistemasalao-0.0.1-SNAPSHOT.jar sistema.jar
# O plano grátis tem 512 MB: o Java usa no máximo 75% disso
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75"
EXPOSE 8080
CMD ["java", "-jar", "sistema.jar"]
