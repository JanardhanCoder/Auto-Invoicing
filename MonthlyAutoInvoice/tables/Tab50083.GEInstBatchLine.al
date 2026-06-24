table 60004 "GE Inst. Batch Line"
{
    Caption = 'GE Inst. Batch Line';
    DataClassification = ToBeClassified;

    fields
    {
        field(1; "Batch No."; Code[20]) { TableRelation = "GE Inst. Batch Header"; }
        field(2; "Line No."; Integer) { }
        field(10; "Customer No."; Code[20]) { TableRelation = Customer; }
        field(11; "Property No."; Code[20]) { }
        field(12; "Unit No."; Code[20]) { }
        field(20; "Plan No."; Code[20]) { }     // link to your payment plan
        field(21; "Plan Line No."; Integer) { }
        field(30; "Due Date"; Date) { }
        field(31; Amount; Decimal) { }
        field(40; "Sales Invoice No."; Code[20]) { TableRelation = "Sales Header"."No." WHERE("Document Type" = const(Invoice)); }
        field(41; "Posted Invoice No."; Code[20]) { TableRelation = "Sales Invoice Header"."No."; }
        field(50; Status; Option) { OptionMembers = Ready,Prepared,Posted,Sent,Error; }
        field(60; "Email To"; Text[250]) { }
        field(61; "Email CC"; Text[250]) { }
        field(62; "Email BCC"; Text[250]) { }
        field(90; "Error Message"; Text[250]) { }
    }

    keys
    {
        key(PK; "Batch No.", "Line No.") { Clustered = true; }
        key(ByCustomer; "Batch No.", "Customer No.") { }
    }
}

