use serde::{Deserialize, Serialize};
use uuid::Uuid;

#[derive(Clone, Copy, Debug, Deserialize, Serialize, PartialEq, Eq)]
#[serde(rename_all="SCREAMING_SNAKE_CASE")]
pub enum State { Proposed, ApprovalPending, Approved, SubmissionPending, Submitted, SettledOnBesu, Reconciled, Rejected, Expired, Cancelled, RetryableFailure, ManualReview }

#[derive(Clone, Debug, Deserialize, Serialize)]
pub struct Trade { pub id: Uuid, pub seller: String, pub buyer: String, pub asset: String, pub asset_amount: u64, pub cash_amount: u64, pub state: State, pub besu_tx: Option<String> }

impl Trade {
    pub fn transition(&mut self, next: State) -> Result<(), &'static str> {
        use State::*;
        let valid = matches!((self.state,next), (Proposed,ApprovalPending|Rejected|Cancelled|Expired) | (ApprovalPending,Approved|Rejected|Cancelled|Expired|RetryableFailure) | (Approved,SubmissionPending|Cancelled|Expired) | (SubmissionPending,Submitted|RetryableFailure|ManualReview) | (Submitted,SettledOnBesu|RetryableFailure|ManualReview) | (SettledOnBesu,Reconciled|ManualReview) | (RetryableFailure,SubmissionPending|ManualReview));
        if !valid { return Err("invalid workflow transition"); } self.state=next; Ok(())
    }
}

#[cfg(test)] mod tests {
    use super::*;
    #[test] fn only_approved_trade_can_submit() { let mut t=Trade{id:Uuid::nil(),seller:"s".into(),buyer:"b".into(),asset:"a".into(),asset_amount:1,cash_amount:2,state:State::Proposed,besu_tx:None}; assert!(t.transition(State::Submitted).is_err()); t.transition(State::ApprovalPending).unwrap(); t.transition(State::Approved).unwrap(); t.transition(State::SubmissionPending).unwrap(); assert!(t.transition(State::Submitted).is_ok()); }
}
