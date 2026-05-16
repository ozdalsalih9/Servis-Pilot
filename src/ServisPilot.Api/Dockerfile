FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
WORKDIR /src

COPY src/ServisPilot.sln ./src/
COPY src/ServisPilot.Api/ ./src/ServisPilot.Api/
COPY src/ServisPilot.Application/ ./src/ServisPilot.Application/
COPY src/ServisPilot.Domain/ ./src/ServisPilot.Domain/
COPY src/ServisPilot.Infrastructure/ ./src/ServisPilot.Infrastructure/

RUN dotnet restore ./src/ServisPilot.Api/ServisPilot.Api.csproj
RUN dotnet publish ./src/ServisPilot.Api/ServisPilot.Api.csproj -c Release -o /app/publish /p:UseAppHost=false

FROM mcr.microsoft.com/dotnet/aspnet:9.0 AS final
WORKDIR /app
COPY --from=build /app/publish .
EXPOSE 8080
ENTRYPOINT ["dotnet", "ServisPilot.Api.dll"]
