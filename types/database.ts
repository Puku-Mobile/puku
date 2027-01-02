
export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[]

export type Database = {
  
  "graphql_public": {
          Tables: {
            [_ in never]: never
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "graphql":
{ Args: { "extensions"?: Json,"operationName"?: string,"query"?: string,"variables"?: Json }; Returns: Json
                           }
          }
          Enums: {
            [_ in never]: never
          }
          CompositeTypes: {
            [_ in never]: never
          }
        },"public": {
          Tables: {
            "chore_schedule_generations": {
                  Row: {
                    "generated_for": string,"schedule_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "generated_for": string,"schedule_id": string
                  }
                  Update: {
                    "generated_for"?: string,"schedule_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "chore_schedule_generations_schedule_id_fkey"
      columns: ["schedule_id"]
isOneToOne: false
      referencedRelation: "chore_schedules"
      referencedColumns: ["id"]
    }
                  ]
                },"chore_schedules": {
                  Row: {
                    "assigned_to": string | null,"chore_type": Database["public"]['Enums']["chore_type"],"created_at": string,"created_by": string | null,"day_of_month": number | null,"days_of_week": (number)[] | null,"frequency": Database["public"]['Enums']["chore_frequency"],"id": string,"is_active": boolean,"notes": string | null,"pet_id": string,"times_of_day": (string)[]
                  }
                  ComputedFields: never
                  Insert: {
                    "assigned_to"?: string | null,"chore_type": Database["public"]['Enums']["chore_type"],"created_at"?: string,"created_by"?: string | null,"day_of_month"?: number | null,"days_of_week"?: (number)[] | null,"frequency": Database["public"]['Enums']["chore_frequency"],"id"?: string,"is_active"?: boolean,"notes"?: string | null,"pet_id": string,"times_of_day": (string)[]
                  }
                  Update: {
                    "assigned_to"?: string | null,"chore_type"?: Database["public"]['Enums']["chore_type"],"created_at"?: string,"created_by"?: string | null,"day_of_month"?: number | null,"days_of_week"?: (number)[] | null,"frequency"?: Database["public"]['Enums']["chore_frequency"],"id"?: string,"is_active"?: boolean,"notes"?: string | null,"pet_id"?: string,"times_of_day"?: (string)[]
                  }
                  Relationships: [
                    {
      foreignKeyName: "chore_schedules_assigned_to_fkey"
      columns: ["assigned_to"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "chore_schedules_created_by_fkey"
      columns: ["created_by"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "chore_schedules_pet_id_fkey"
      columns: ["pet_id"]
isOneToOne: false
      referencedRelation: "pets"
      referencedColumns: ["id"]
    }
                  ]
                },"chores": {
                  Row: {
                    "assigned_to": string | null,"chore_type": Database["public"]['Enums']["chore_type"],"completed_at": string | null,"completed_by": string | null,"created_at": string,"created_by": string | null,"due_at": string,"id": string,"notes": string | null,"pet_id": string,"schedule_id": string | null,"scheduled_for": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "assigned_to"?: string | null,"chore_type": Database["public"]['Enums']["chore_type"],"completed_at"?: string | null,"completed_by"?: string | null,"created_at"?: string,"created_by"?: string | null,"due_at": string,"id"?: string,"notes"?: string | null,"pet_id": string,"schedule_id"?: string | null,"scheduled_for"?: string | null
                  }
                  Update: {
                    "assigned_to"?: string | null,"chore_type"?: Database["public"]['Enums']["chore_type"],"completed_at"?: string | null,"completed_by"?: string | null,"created_at"?: string,"created_by"?: string | null,"due_at"?: string,"id"?: string,"notes"?: string | null,"pet_id"?: string,"schedule_id"?: string | null,"scheduled_for"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "chores_assigned_to_fkey"
      columns: ["assigned_to"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "chores_completed_by_fkey"
      columns: ["completed_by"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "chores_created_by_fkey"
      columns: ["created_by"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "chores_pet_id_fkey"
      columns: ["pet_id"]
isOneToOne: false
      referencedRelation: "pets"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "chores_schedule_fkey"
      columns: ["schedule_id","pet_id","chore_type"]
isOneToOne: false
      referencedRelation: "chore_schedules"
      referencedColumns: ["id","pet_id","chore_type"]
    }
                  ]
                },"pets": {
                  Row: {
                    "created_at": string,"id": string,"name": string,"pet_type": Database["public"]['Enums']["pet_type"],"status": Database["public"]['Enums']["pet_status"],"status_updated_at": string | null,"status_updated_by": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"id"?: string,"name": string,"pet_type": Database["public"]['Enums']["pet_type"],"status"?: Database["public"]['Enums']["pet_status"],"status_updated_at"?: string | null,"status_updated_by"?: string | null
                  }
                  Update: {
                    "created_at"?: string,"id"?: string,"name"?: string,"pet_type"?: Database["public"]['Enums']["pet_type"],"status"?: Database["public"]['Enums']["pet_status"],"status_updated_at"?: string | null,"status_updated_by"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "pets_status_updated_by_fkey"
      columns: ["status_updated_by"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    }
                  ]
                },"posts": {
                  Row: {
                    "caption": string | null,"created_at": string,"id": string,"pet_id": string,"photo_path": string,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "caption"?: string | null,"created_at"?: string,"id"?: string,"pet_id": string,"photo_path": string,"user_id": string
                  }
                  Update: {
                    "caption"?: string | null,"created_at"?: string,"id"?: string,"pet_id"?: string,"photo_path"?: string,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "posts_pet_id_fkey"
      columns: ["pet_id"]
isOneToOne: false
      referencedRelation: "pets"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "posts_user_id_fkey"
      columns: ["user_id"]
isOneToOne: false
      referencedRelation: "profiles"
      referencedColumns: ["id"]
    }
                  ]
                },"profiles": {
                  Row: {
                    "avatar_path": string | null,"created_at": string,"first_name": string,"id": string,"last_name": string,"user_type": Database["public"]['Enums']["user_type"]
                  }
                  ComputedFields: never
                  Insert: {
                    "avatar_path"?: string | null,"created_at"?: string,"first_name": string,"id": string,"last_name": string,"user_type"?: Database["public"]['Enums']["user_type"]
                  }
                  Update: {
                    "avatar_path"?: string | null,"created_at"?: string,"first_name"?: string,"id"?: string,"last_name"?: string,"user_type"?: Database["public"]['Enums']["user_type"]
                  }
                  Relationships: [
                    
                  ]
                }
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "chore_catch_up_days":
{ Args: Record<PropertyKey, never>; Returns: number
                           },
"family_date":
{ Args: { "instant": string }; Returns: string
                           },
"family_time_zone":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"generate_chores_for_date":
{ Args: { "target": string }; Returns: number
                           },
"generate_chores_for_recent_days":
{ Args: { "today": string }; Returns: number
                           },
"generate_recent_chores":
{ Args: Record<PropertyKey, never>; Returns: number
                           },
"name_from_sign_up_metadata":
{ Args: { "field": string,"metadata": Json }; Returns: string
                           }
          }
          Enums: {
            "chore_frequency": "daily"|"weekly"|"monthly","chore_type": "feed"|"walk"|"bathe"|"medicine"|"wash_food_bowls"|"clean_litter_box"|"brush"|"greenie","pet_status": "at_home"|"outside","pet_type": "dog"|"cat","user_type": "admin"|"user"
          }
          CompositeTypes: {
            [_ in never]: never
          }
        }
}

type DatabaseWithoutInternals = Omit<Database, '__InternalSupabase'>

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
  ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
      Row: infer R
    }
    ? R
    : never
  : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Insert: infer I
    }
    ? I
    : never
  : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Update: infer U
    }
    ? U
    : never
  : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
  ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
  : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
  ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
  : never

export const Constants = {
  "graphql_public": {
          Enums: {
            
          }
        },"public": {
          Enums: {
            "chore_frequency": ["daily", "weekly", "monthly"],"chore_type": ["feed", "walk", "bathe", "medicine", "wash_food_bowls", "clean_litter_box", "brush", "greenie"],"pet_status": ["at_home", "outside"],"pet_type": ["dog", "cat"],"user_type": ["admin", "user"]
          }
        }
} as const
