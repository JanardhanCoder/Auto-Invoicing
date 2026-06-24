namespace ALProject.ALProject;
using Microsoft.Foundation.NoSeries;
using Microsoft.Sales.History;
page 60007 "GE Inst. Batch Card"
{
    ApplicationArea = All;
    Caption = 'GE Inst. Batch Card';
    PageType = Card;
    SourceTable = "GE Inst. Batch Header";
    UsageCategory = Tasks;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { Editable = true; }
                field(Description; Rec.Description) { }
                field("Property No."; Rec."Property No.") { }
                field("Due Date From"; Rec."Due Date From") { }
                field("Due Date To"; Rec."Due Date To") { }
                field("Posting Date"; Rec."Posting Date") { }
                field(Status; Rec.Status) { Editable = false; }
            }
            part(Lines; "GE Inst. Batch Lines")
            {
                SubPageLink = "Batch No." = field("No.");
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(GetDueLines)
            {
                Caption = 'Get Due Lines';
                Image = GetLines;
                trigger OnAction()
                var
                    Mgt: Codeunit "GE Inst. Billing Mgt";
                begin
                    Mgt.FillBatchLines(Rec);
                    CurrPage.Update(false);
                end;
            }
            action(PrepareInvoices)
            {
                Caption = 'Prepare Invoices';
                Image = CreateDocuments;
                trigger OnAction()
                var
                    Mgt: Codeunit "GE Inst. Billing Mgt";
                    lines: Record "GE Inst. Batch Line";
                begin
                    // Mgt.CreateInvoiceFromBatchLine(Rec, lines);
                    // // Mgt.PrepareInvoices(Rec);
                    // CurrPage.Update(false);
                    lines.Reset();
                    lines.SetRange("Batch No.", Rec."No.");
                    if lines.FindSet() then
                        repeat
                            Mgt.CreateInvoiceFromBatchLine(Rec, lines);
                        until lines.Next() = 0;
                end;
            }
           // action(PostAndSend)
            // {
            //     Caption = 'Post & Send';
            //     Image = PostBatch;
            //     Visible = false;
            //     trigger OnAction()
            //     var
            //         Mgt: Codeunit "GE Inst. Billing Mgt";
            //         SalesInv: Record "Sales Invoice Header";
            //     begin
            //         repeat begin
            //             Mgt.PostAndSendBatch(Rec);
            //             CurrPage.Update(false);
            //         end until SalesInv.Next() = 0;
            //     end;
            // }
            action("Post & Send")
            {
                Image = PostBatch;
                trigger OnAction()
                var
                    Mgt: Codeunit "GE Inst. Billing Mgt";
                begin
                    Mgt.PostMultipleInvoices(Rec."No.");
                    Message('Invoices posted successfully.');
                end;
            }
        }
    }
    trigger OnNewRecord(BelowxRec: Boolean)
    var
        NoSeries: Codeunit "No. Series";
        Setup: Record "GE Inst. Billing Setup";
    begin
        Setup.Get('SETUP');
        Rec."No." := NoSeries.GetNextNo(Setup."Batch No. Series", WorkDate(), true);
        Rec."Posting Date" := WorkDate();
        Rec.Status := Rec.Status::Open;
        Rec."Created By" := UserId();
        Rec."Created At" := CurrentDateTime();
    end;
}
page 60009 "GE Inst. Batch Lines"
{
    PageType = ListPart;
    SourceTable = "GE Inst. Batch Line";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(r)
            {
                field("Customer No."; Rec."Customer No.") { }
                field("Property No."; Rec."Property No.") { TableRelation = Property; }
                field("Unit No."; Rec."Unit No.") { TableRelation = Unit; }
                field("Plan Line No."; Rec."Plan Line No.") { ApplicationArea = all; }
                field("Due Date"; Rec."Due Date") { }
                field(Amount; Rec.Amount) { }
                field(Status; Rec.Status) { }
                field("Sales Invoice No."; Rec."Sales Invoice No.") { }
                field("Posted Invoice No."; Rec."Posted Invoice No.") { }
                field("Email To"; Rec."Email To") { }
                field("Error Message"; Rec."Error Message") { }
            }
        }
    }
}
