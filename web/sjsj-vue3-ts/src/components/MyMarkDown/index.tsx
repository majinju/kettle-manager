import { defineComponent, reactive, watch } from "vue";
import { isEmpty, jsonFormat } from "@/utils/common"
import axios from "@/axios";
import { ElMessage } from "element-plus";
import {VxeUI} from '@majinju/vxe-pc-ui'

export default defineComponent({
    name: "MyMarkDown",
    inheritAttrs: true,
    props: {
        /**
         * 输入值
         */
        modelValue: {
            type: String
        },
        /**
         * 代码类型，传了就作为代码编辑器，不传就是普通markdown编辑器
         */
        codeType: {
            type: String
        },
        mode: {
            type: String
        }
    },
    emits: ["update:modelValue"],
    setup(props, context) {
        const myData = reactive({
            value: "",
            codeType: props.codeType,
            toolbar: {
                uploadFile: {
                    title: '上传文件',
                    icon: 'fa fa-upload',
                    async action(editor: any) {
                        const { file, files } = await VxeUI.readFile({
                            multiple: true
                        })
                        const formBody = new FormData();
                        formBody.append("sys.authCode", "QTQX");
                        formBody.append("sys.cllx", "upload");
                        formBody.append("yobj.sjzt", "default");
                        for (let i = 0; i < files.length; i++) {
                            formBody.append("files", files[i]);
                        }
                        axios.upload(formBody).then((res) => {
                            if (res.status) {
                                editor.insert(function (selected: any) {
                                    let content = "";
                                    for (let i = 0; i < res.data.length; i++) {
                                        const f = res.data[i];
                                        content += "1. [" + f.wjm + "](" + axios.getBaseURL() + "/default/SYS_QX_QTQX/download?yobj.id=" + f.id + ")\n"
                                    }
                                    return {
                                        text: `${content}`,
                                        selected: "",
                                    };
                                });
                                ElMessage.info("上传成功：" + res.data.length);
                            }
                        });
                    }
                },
                codeType: {
                    title: '代码风格',
                    icon: 'fa fa-tag',
                    menus: [
                        {
                            name: 'json',
                            text: 'json格式',
                            action() {
                                myData.codeType = "json"
                                setValue(props.modelValue)
                            },
                        },
                        {
                            name: 'sql',
                            text: 'sql格式',
                            action() {
                                myData.codeType = "sql"
                                setValue(props.modelValue)
                            },
                        },
                        {
                            name: 'java',
                            text: 'java格式',
                            action() {
                                myData.codeType = "java"
                                setValue(props.modelValue)
                            },
                        },
                        {
                            name: 'javascript',
                            text: 'javascript格式',
                            action() {
                                myData.codeType = "javascript"
                                setValue(props.modelValue)
                            },
                        },
                        {
                            name: 'code',
                            text: '任何代码',
                            action() {
                                myData.codeType = "code"
                                setValue(props.modelValue)
                            },
                        },
                        {
                            name: 'null',
                            text: '无格式',
                            action() {
                                myData.codeType = ""
                                setValue(props.modelValue)
                            },
                        },
                    ],
                }
            }
        });
        /**
         * 设置值
         * @param val 值
         */
        const setValue = (val: any) => {
            if (!val) {
                //设置默认值
                if (myData.codeType === 'json') {
                    //json编辑器
                    val = "{}"
                } else {
                    val = "";
                }
                context.emit('update:modelValue', val)
            }
            if(typeof val === "object"){
                val = JSON.stringify(val)
            }
            val = val.replace(/\(##urlRoot##/g, `(${axios.getBaseURL()}/`);
            if (myData.codeType === 'json') {
                val = jsonFormat(val);
            }
            if (myData.codeType === "code") {
                //设置了代码类型
                myData.value = "```\n" + val + "\n```"
            } else if (myData.codeType) {
                //设置了代码类型
                myData.value = "```" + myData.codeType + "\n" + val + "\n```"
            } else {
                //普通markdown编辑器
                myData.value = val
            }
        }
        setValue(props.modelValue)
        watch(() => props.modelValue, function (newValue) {
            setValue(newValue)
        });
        const valChange = function (val: any) {
            let newVal=val?val.replace(new RegExp(`\\(${axios.getBaseURL()}/`,
                    "g"),"(##urlRoot##"):val
            if (!isEmpty(myData.codeType)) {
                context.emit('update:modelValue', newVal.replace(/```.*\n/, "").replace("\n```", ""))
            } else {
                context.emit('update:modelValue', newVal)
            }
        }
        /**
         * 上传图片
         * @param event 事件
         * @param insertImage 插入图片方法
         * @param files 文件列表
         */
        const uploadImage = (event: any, insertImage: any, files: any) => {
            const formBody = new FormData();
            formBody.append("sys.authCode", "QTQX");
            formBody.append("sys.cllx", "upload");
            formBody.append("yobj.sjzt", "default");
            for (let i = 0; i < files.length; i++) {
                formBody.append("files", files[i]);
            }
            axios.upload(formBody).then((res) => {
                if (res.status) {
                    const f = res.data[0];
                    insertImage({
                        url: axios.getBaseURL() + "/default/SYS_QX_QTQX/download?yobj.id=" + f.id,
                        desc: f.wjm,
                        // width: 'auto',
                        // height: 'auto',
                    });
                    ElMessage.info("上传图片成功");
                }
            });
        }

        return {
            myData,
            valChange,
            uploadImage
        }
    },
    render() {
        return (
            <v-md-editor v-model={this.myData.value}
                mode={this.mode}
                left-toolbar={"undo redo clear | codeType h bold italic strikethrough quote | ul ol table hr | link image uploadFile code "}
                toolbar={this.myData.toolbar}
                onChange={this.valChange}
                disabled-menus={[]}
                onUpload-image={this.uploadImage} />
        )

    }
})
