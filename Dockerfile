FROM prom/alertmanager:v0.27.0 AS alertmanager-bin

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /etc/alertmanager /alertmanager
COPY --from=alertmanager-bin /bin/alertmanager /bin/alertmanager
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
