FROM debian:stable-slim
RUN useradd -m game
COPY campaign-server /home/game/campaign-server
RUN chmod +x /home/game/campaign-server
USER game
EXPOSE 7777/udp
CMD ["/home/game/campaign-server", "--headless", "--", "server", "port=7777", "bots=1", "map=2"]
