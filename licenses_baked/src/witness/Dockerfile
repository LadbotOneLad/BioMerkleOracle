# Dockerfile for XYO Witness + SymPy Invariants
# Architect: AiAgency101
# Immutable Ledger & Mathematical Invariants

FROM python:3.11-alpine

WORKDIR /app

# Install build dependencies for SymPy + psycopg2
RUN apk add --no-cache --virtual .build-deps \
    gcc \
    musl-dev \
    postgresql-dev \
    && apk add --no-cache \
    curl

# Copy requirements
COPY requirements.xyo.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.xyo.txt

# Remove build dependencies to reduce image size
RUN apk del .build-deps

# Copy source
COPY src/witness/xyo_sympy.py .

# Create non-root user
RUN adduser -D -u 1000 witness && chown -R witness:witness /app
USER witness

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

# Run
CMD ["python", "xyo_sympy.py"]
