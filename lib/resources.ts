// field: [column, label, type, required?]  type: text | number | datetime-local | ref:<table> | a|b|c
export type Field = [string, string, string, boolean?];
export const resources: Record<string, { title: string; table: string; fields: Field[]; done?: [string, string, "now" | string | boolean] }> = {
  companies: { title: "Companies", table: "companies", fields: [["name","Name","text",true],["domain","Website domain","text"],["industry","Industry","text"],["city","City","text"],["country","Country","text"],["employees","Employees","number"]] },
  contacts: { title: "Contacts", table: "contacts", fields: [["full_name","Name","text",true],["company_id","Company","ref:companies",true],["title","Job title","text"],["email","Email","text"],["phone","Phone","text"]] },
  calls: { title: "Calls", table: "activities", fields: [["campaign_id","Campaign","ref:campaigns",true],["contact_id","Contact","ref:contacts",true],["outcome","Outcome","No answer|Busy|Call back requested|Connected|Interested|Not interested|Send information|Wrong number|Meeting booked|DNC request",true],["summary","Summary","text"],["feedback","Feedback","text"]] },
  "follow-ups": { title: "Follow-ups", table: "follow_ups", done: ["Complete","completed_at","now"], fields: [["campaign_id","Campaign","ref:campaigns",true],["contact_id","Contact","ref:contacts",true],["due_at","Due (IST)","datetime-local",true],["note","Note","text"]] },
  meetings: { title: "Meetings", table: "meetings", done: ["Mark completed","status","completed"], fields: [["campaign_id","Campaign","ref:campaigns",true],["contact_id","Contact","ref:contacts",true],["title","Title","text",true],["starts_at","Starts (IST)","datetime-local",true],["link","Meeting link","text"]] },
  dnc: { title: "Do not contact", table: "dnc_records", done: ["Lift restriction","active",false], fields: [["kind","Type","email|phone|domain|company",true],["value","Value","text",true],["reason","Reason","text",true],["campaign_id","Campaign (blank = all)","ref:campaigns"]] },
};
resources.templates = { title: "Email templates", table: "templates", fields: [["campaign_id","Campaign","ref:campaigns",true],["name","Template name","text",true],["subject","Subject","text",true],["body","Body (use {first_name}, {company}, {title})","area",true]] };
resources.objections = { title: "Objection library", table: "objections", fields: [["objection","Objection","text",true],["reply","Reply that worked","area",true]] };
export const nameCol: Record<string, string> = { templates: "name", companies: "name", contacts: "full_name", campaigns: "name" };
