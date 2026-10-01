FROM rocker/r-ver:4.3.2

# Security Metadata
LABEL maintainer="prajwal-jogi"
LABEL version="2.0.0"
LABEL description="IBM Telco Churn XGBoost Prediction API - Hardened Production ML Service"
LABEL security.hardened="true"

# Install minimal system dependencies required for Plumber and XGBoost
RUN apt-get update && apt-get install -y --no-install-recommends \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    libsodium-dev \
    curl \
    && rm -rf /var/lib/apt/lists/* || { echo 'apt-get install failed'; exit 1; }

# Install production R packages
RUN R -e "tryCatch(install.packages(c('plumber', 'xgboost'), repos='http://cran.us.r-project.org'), error=function(e){quit(status=1)})"

WORKDIR /app

# Enforce dedicated unprivileged user execution
RUN useradd -m appuser && chown -R appuser:appuser /app
USER appuser

# Copy application artifacts with unprivileged ownership
COPY --chown=appuser:appuser src/api.R /app/src/api.R
COPY --chown=appuser:appuser xgboost_churn_model.rds /app/

EXPOSE 8000

# Automated healthcheck against Plumber /health endpoint
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD curl -f http://localhost:8000/health || exit 1

CMD ["R", "-e", "tryCatch(plumber::plumb('src/api.R')$run(port=8000, host='0.0.0.0'), error=function(e){quit(status=1)})"]
