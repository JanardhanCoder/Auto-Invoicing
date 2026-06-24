namespace ALProject.ALProject;

page 60008 "GE Installment Batch List"
{
    PageType = List;
    ApplicationArea = All;
    SourceTable = "GE Inst. Batch Header";
    CardPageId = "GE Inst. Batch Card";
    UsageCategory = Lists;
    Caption = 'GE Installment Batch List';
    layout
    {
        area(content)
        {
            repeater(r)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field("Property No."; Rec."Property No.") { ApplicationArea = All; }
                field("Due Date From"; Rec."Due Date From") { ApplicationArea = All; }
                field("Due Date To"; Rec."Due Date To") { ApplicationArea = All; }
                field("Posting Date"; Rec."Posting Date") { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(OpenCard)
            {
                Caption = 'Open';
                ApplicationArea = All;
                RunObject = page "GE Inst. Batch Card";
                RunPageLink = "No." = field("No.");
            }
        }
    }
}
