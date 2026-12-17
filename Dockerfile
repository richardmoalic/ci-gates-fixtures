FROM scratch
LABEL org.opencontainers.image.title="ci-gates negative-consumer-verify fixture"
COPY src/app.txt /app/app.txt
COPY package/node_modules/lodash/package.json /app/node_modules/lodash/package.json
