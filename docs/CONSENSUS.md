# Consensus configuration status

The supplied Besu genesis sets QBFT parameters but contains no generated validator extraData or node keys, and the present Compose profile starts only one validator. It cannot form the required four-validator network. Do not interpret it as consensus validation. Fabric `configtx.yaml` sketches SmartBFT ordering and organization profiles but requires generated MSP/TLS material and validation against the pinned Fabric binaries; no channel or orderer network has been started. Raft alternative and failure demonstrations remain outstanding.
