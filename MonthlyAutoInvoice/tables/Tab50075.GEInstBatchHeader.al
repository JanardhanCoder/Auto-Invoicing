table 60003 "GE Inst. Batch Header"
{
    Caption = 'GE Inst. Batch Header"';
    DataClassification = ToBeClassified;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Description; Text[100]) { }
        field(10; "Property No."; Code[20]) { TableRelation = Property; }
        field(20; "Due Date From"; Date) { }
        field(21; "Due Date To"; Date) { }
        field(30; "Posting Date"; Date) { }
        field(40; Status; Option)
        {
            OptionMembers = Open,Prepared,Posted,Sent,Closed;
        }
        field(90; "Created By"; Code[50]) { Editable = false; }
        field(91; "Created At"; DateTime) { Editable = false; }
    }

    keys { key(PK; "No.") { Clustered = true; } }
}
