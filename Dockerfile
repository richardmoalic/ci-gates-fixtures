FROM scratch
LABEL org.opencontainers.image.title="ci-gates single-image fixture"
COPY src/app.txt /app/app.txt
