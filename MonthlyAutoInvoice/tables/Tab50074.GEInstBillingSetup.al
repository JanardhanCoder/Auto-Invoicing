table 60005 "GE Inst. Billing Setup"
{
    Caption = 'GE Inst. Billing Setup';
    DataClassification = ToBeClassified;

    fields
    {
        field(1; "Primary Key"; Code[10]) { DataClassification = SystemMetadata; }
        field(10; "Batch No. Series"; Code[20]) { TableRelation = "No. Series"; }
        field(20; "Installment G/L Account No."; Code[20]) { TableRelation = "G/L Account"; }
        field(21; "Installment Item No."; Code[20]) { TableRelation = Item; }
        field(30; "Gen. Prod. Posting Group"; Code[20]) { TableRelation = "Gen. Product Posting Group"; }
        field(31; "VAT Prod. Posting Group"; Code[20]) { TableRelation = "VAT Product Posting Group"; }
        field(40; "Invoice Report ID"; Integer) { }
        field(50; "Email Subject Template"; Text[250]) { }
        field(51; "Email Body Template"; Blob) { SubType = Memo; }
    }

    keys { key(PK; "Primary Key") { Clustered = true; } }
}

page 60006 "GE Inst. Billing Setup Card"
{
    PageType = Card;
    SourceTable = "GE Inst. Billing Setup";
    ApplicationArea = All;
    UsageCategory = Administration;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Batch No. Series"; Rec."Batch No. Series") { }
                field("Invoice Report ID"; Rec."Invoice Report ID") { }
            }
            group(BillingLine)
            {
                field("Installment G/L Account No."; Rec."Installment G/L Account No.") { }
                field("Installment Item No."; Rec."Installment Item No.") { }
                field("Gen. Prod. Posting Group"; Rec."Gen. Prod. Posting Group") { }
                field("VAT Prod. Posting Group"; Rec."VAT Prod. Posting Group") { }
            }
            group(EmailTemplates)
            {
                field("Email Subject Template"; Rec."Email Subject Template") { }
                field("Email Body Template"; Rec."Email Body Template") { MultiLine = true; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        if Rec.IsEmpty() then begin
            Rec.Init();
            Rec."Primary Key" := 'SETUP';
            Rec.Insert();
        end;
    end;
}
