FROM golang:1.25

WORKDIR /app

COPY . .

RUN go mod init pagos || true

RUN go mod tidy

RUN go build -o pagos

EXPOSE 8003

ENTRYPOINT ["./pagos"]