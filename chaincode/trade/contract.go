package trade

import (
	"encoding/json"
	"fmt"
	"time"

	"github.com/hyperledger/fabric-contract-api-go/contractapi"
)

type Contract struct{ contractapi.Contract }

type Trade struct {
	ID             string `json:"id"`
	IssuerMSP      string `json:"issuerMsp"`
	Seller         string `json:"seller"`
	Buyer          string `json:"buyer"`
	Instrument     string `json:"instrument"`
	AssetAmount    string `json:"assetAmount"`
	CashAmount     string `json:"cashAmount"`
	Status         string `json:"status"`
	Approvals      []string `json:"approvals"`
	CreatedAt      string `json:"createdAt"`
	SettlementHash string `json:"settlementHash,omitempty"`
}

func (c *Contract) CreateTrade(ctx contractapi.TransactionContextInterface, id, seller, buyer, instrument, assetAmount, cashAmount string) error {
	if id == "" || seller == "" || buyer == "" || seller == buyer || assetAmount == "" || cashAmount == "" { return fmt.Errorf("invalid trade fields") }
	key, err := ctx.GetStub().CreateCompositeKey("trade", []string{id}); if err != nil { return err }
	exists, err := ctx.GetStub().GetState(key); if err != nil { return err }; if exists != nil { return fmt.Errorf("trade %s already exists", id) }
	msp, err := ctx.GetClientIdentity().GetMSPID(); if err != nil { return err }
	// Fabric transaction timestamp is deterministic within endorsed proposal.
	txTime, err := ctx.GetStub().GetTxTimestamp(); if err != nil { return err }
	created := time.Unix(txTime.Seconds, int64(txTime.Nanos)).UTC().Format(time.RFC3339Nano)
	t := Trade{ID:id, IssuerMSP:msp, Seller:seller, Buyer:buyer, Instrument:instrument, AssetAmount:assetAmount, CashAmount:cashAmount, Status:"APPROVAL_PENDING", Approvals:[]string{}, CreatedAt:created}
	b, err := json.Marshal(t); if err != nil { return err }; if err = ctx.GetStub().PutState(key, b); err != nil { return err }
	return ctx.GetStub().SetEvent("TradeCreated", b)
}

func (c *Contract) ApproveTrade(ctx contractapi.TransactionContextInterface, id string) error {
	msp, err := ctx.GetClientIdentity().GetMSPID(); if err != nil { return err }
	if msp != "IssuerMSP" && msp != "CustodianMSP" && msp != "SettlementMSP" && msp != "ComplianceMSP" { return fmt.Errorf("MSP %s cannot approve trades", msp) }
	key, err := ctx.GetStub().CreateCompositeKey("trade", []string{id}); if err != nil { return err }
	b, err := ctx.GetStub().GetState(key); if err != nil { return err }; if b == nil { return fmt.Errorf("trade %s not found", id) }
	var t Trade; if err = json.Unmarshal(b, &t); err != nil { return err }; if t.Status != "APPROVAL_PENDING" { return fmt.Errorf("trade is %s", t.Status) }
	for _, approval := range t.Approvals { if approval == msp { return fmt.Errorf("duplicate approval from %s", msp) } }
	t.Approvals = append(t.Approvals, msp)
	if len(t.Approvals) >= 2 { t.Status = "APPROVED" }
	b, err = json.Marshal(t); if err != nil { return err }; if err = ctx.GetStub().PutState(key, b); err != nil { return err }
	return ctx.GetStub().SetEvent("TradeApproved", b)
}

func (c *Contract) RecordSettlement(ctx contractapi.TransactionContextInterface, id, txHash string) error {
	msp, err := ctx.GetClientIdentity().GetMSPID(); if err != nil { return err }; if msp != "SettlementMSP" { return fmt.Errorf("SettlementMSP required") }
	key, err := ctx.GetStub().CreateCompositeKey("trade", []string{id}); if err != nil { return err }; b, err := ctx.GetStub().GetState(key); if err != nil { return err }; if b == nil { return fmt.Errorf("trade not found") }
	var t Trade; if err = json.Unmarshal(b, &t); err != nil { return err }; if t.Status != "APPROVED" || txHash == "" { return fmt.Errorf("trade not approved or missing settlement hash") }
	t.Status = "SETTLED_ON_BESU"; t.SettlementHash = txHash; b, err = json.Marshal(t); if err != nil { return err }; if err = ctx.GetStub().PutState(key, b); err != nil { return err }; return ctx.GetStub().SetEvent("SettlementRecorded", b)
}

func (c *Contract) ReadTrade(ctx contractapi.TransactionContextInterface, id string) (*Trade, error) {
	key, err := ctx.GetStub().CreateCompositeKey("trade", []string{id}); if err != nil { return nil, err }; b, err := ctx.GetStub().GetState(key); if err != nil { return nil, err }; if b == nil { return nil, fmt.Errorf("trade not found") }; var t Trade; err = json.Unmarshal(b, &t); return &t, err
}
