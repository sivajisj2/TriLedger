package main

import (
	"log"
	"github.com/hyperledger/fabric-contract-api-go/contractapi"
	"github.com/sivajisj2/triledger/chaincode/trade"
)

func main() {
	c, err := contractapi.NewChaincode(&trade.Contract{})
	if err != nil { log.Panicf("create chaincode: %v", err) }
	if err = c.Start(); err != nil { log.Panicf("start chaincode: %v", err) }
}
