FROM golang:1.23.4-bookworm AS build
WORKDIR /src
COPY go.mod ./
RUN go mod download
COPY trade ./trade
RUN CGO_ENABLED=0 GOOS=linux go build -trimpath -o /out/chaincode ./trade
FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /out/chaincode /chaincode
ENV CHAINCODE_ID=triledger_1.0
ENTRYPOINT ["/chaincode"]
